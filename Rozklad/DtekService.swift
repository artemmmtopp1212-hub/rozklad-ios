import Foundation

struct TimelineSegment: Identifiable {
    let id = UUID()
    let startText: String
    let endText: String
    let durationText: String
    let isOn: Bool
    let startMin: Int
    let endMin: Int
}

@MainActor
class DtekViewModel: ObservableObject {
    @Published var selectedQueue: String = UserDefaults.standard.string(forKey: "dtek_queue") ?? "8.1"
    @Published var groups: [String] = ["1.1","1.2","2.1","2.2","3.1","3.2","4.1","4.2","5.1","5.2","6.1","6.2","7.1","8.1","9.1","10.1","11.1","12.1","13.1","14.1","15.1","16.1","17.1","18.1"]
    @Published var statusTitle: String = "Черга 8.1 · Світло є"
    @Published var countdownLabel: String = "До відключення світла:"
    @Published var countdownValue: String = "—"
    @Published var isOutageNow: Bool = false
    @Published var updatedAt: String = ""
    @Published var timeline: [TimelineSegment] = []
    @Published var tomorrowTimeline: [TimelineSegment] = []
    @Published var currentProgress: Double = 0

    func selectQueue(_ q: String) {
        selectedQueue = q
        UserDefaults.standard.set(q, forKey: "dtek_queue")
        Task { await refresh() }
    }

    func refresh() async {
        guard let url = URL(string: "https://raw.githubusercontent.com/mrkaktuz/outages-data/data/dtek-dnem.json") else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }

            if let gArr = root["groups"] as? [String], !gArr.isEmpty {
                self.groups = gArr
            }

            guard let schedules = root["schedules"] as? [String: Any],
                  let qObj = schedules[selectedQueue] as? [String: Any],
                  let intervals = qObj["intervals"] as? [[String: Any]] else { return }

            let dateFmt = DateFormatter()
            dateFmt.dateFormat = "yyyy-MM-dd"
            let todayStr = dateFmt.string(from: Date())
            let tomorrowStr = dateFmt.string(from: Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date())

            let iso = ISO8601DateFormatter()
            var todayOff: [(Int, Int)] = []
            var tomorrowOff: [(Int, Int)] = []

            for item in intervals {
                guard let origin = item["origin"] as? String, origin == "fact",
                      let startRaw = item["start"] as? String,
                      let endRaw = item["end"] as? String,
                      let kind = item["kind"] as? String, (kind == "off" || kind == "possible"),
                      let sDate = iso.date(from: startRaw),
                      let eDate = iso.date(from: endRaw) else { continue }

                let cal = Calendar.current
                let sm = cal.component(.hour, from: sDate) * 60 + cal.component(.minute, from: sDate)
                let eh = cal.component(.hour, from: eDate)
                let emRaw = cal.component(.minute, from: eDate)
                let em = (eh == 0 && emRaw == 0 && sm > 0) ? 1440 : (eh * 60 + emRaw)
                if em > sm {
                    if startRaw.hasPrefix(todayStr) { todayOff.append((sm, em)) }
                    else if startRaw.hasPrefix(tomorrowStr) { tomorrowOff.append((sm, em)) }
                }
            }

            todayOff.sort { $0.0 < $1.0 }
            tomorrowOff.sort { $0.0 < $1.0 }

            let builtToday = buildTimeline(todayOff)
            let builtTomorrow = tomorrowOff.isEmpty ? [] : buildTimeline(tomorrowOff)

            let now = Date()
            let cal = Calendar.current
            let nowMin = cal.component(.hour, from: now) * 60 + cal.component(.minute, from: now)
            let curOff = todayOff.first { nowMin >= $0.0 && nowMin < $0.1 }
            let nextOff = todayOff.first { $0.0 > nowMin }

            let qLabel = selectedQueue.hasPrefix("100") ? "ЦЕК \(selectedQueue.dropFirst(3))" : "Черга \(selectedQueue)"
            if let cur = curOff {
                self.isOutageNow = true
                self.statusTitle = "\(qLabel) · Немає світла"
                self.countdownLabel = "До увімкнення світла:"
                self.countdownValue = fmtDur(max(1, cur.1 - nowMin))
            } else if let nxt = nextOff {
                self.isOutageNow = false
                self.statusTitle = "\(qLabel) · Світло є"
                self.countdownLabel = "До відключення світла:"
                self.countdownValue = fmtDur(max(1, nxt.0 - nowMin))
            } else {
                self.isOutageNow = false
                self.statusTitle = "\(qLabel) · Світло є"
                self.countdownLabel = "До кінця дня:"
                self.countdownValue = "Без відключень"
            }

            if let curSeg = builtToday.first(where: { nowMin >= $0.startMin && nowMin < $0.endMin }) {
                let total = Double(max(1, curSeg.endMin - curSeg.startMin))
                self.currentProgress = min(1.0, max(0.0, Double(nowMin - curSeg.startMin) / total))
            } else {
                self.currentProgress = 0
            }

            let hm = DateFormatter()
            hm.dateFormat = "HH:mm"
            self.updatedAt = hm.string(from: now)
            self.timeline = builtToday
            self.tomorrowTimeline = builtTomorrow
        } catch {}
    }

    private func buildTimeline(_ slots: [(Int, Int)]) -> [TimelineSegment] {
        var built: [TimelineSegment] = []
        var cursor = 0
        for (sm, em) in slots {
            if sm > cursor {
                built.append(TimelineSegment(startText: minStr(cursor), endText: minStr(sm), durationText: fmtDur(sm - cursor), isOn: true, startMin: cursor, endMin: sm))
            }
            built.append(TimelineSegment(startText: minStr(sm), endText: minStr(em), durationText: fmtDur(em - sm), isOn: false, startMin: sm, endMin: em))
            cursor = max(cursor, em)
        }
        if cursor < 1440 {
            built.append(TimelineSegment(startText: minStr(cursor), endText: "00:00", durationText: fmtDur(1440 - cursor), isOn: true, startMin: cursor, endMin: 1440))
        }
        return built
    }

    private func minStr(_ min: Int) -> String {
        let m = min >= 1440 ? 0 : min
        return String(format: "%02d:%02d", m / 60, m % 60)
    }

    private func fmtDur(_ mins: Int) -> String {
        if mins >= 60 {
            let h = mins / 60
            let m = mins % 60
            return m > 0 ? "\(h)г \(m)хв" : "\(h)г"
        }
        return "\(mins)хв"
    }
}
