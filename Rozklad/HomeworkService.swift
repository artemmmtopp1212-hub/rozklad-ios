import Foundation

struct HomeworkAttachment: Identifiable {
    let id = UUID()
    let type: String
    let title: String
    let url: String
    let thumbUrl: String
}

struct HomeworkItem: Identifiable {
    let id = UUID()
    let course: String
    let title: String
    let description: String
    let due: String
    let link: String
    let grade: String
    let maxPoints: String
    let attachments: [HomeworkAttachment]

    var uniqueKey: String { link.isEmpty ? "\(course)_\(title)" : link }
}

@MainActor
class HomeworkViewModel: ObservableObject {
    @Published var items: [HomeworkItem] = []
    @Published var isLoading: Bool = false
    @Published var doneKeys: Set<String> = Set(UserDefaults.standard.stringArray(forKey: "hw_done") ?? [])

    private let endpoint = "https://script.google.com/macros/s/AKfycby5P1gl_kxiEbBmhiWMSAaUjYrJ0QpH-8vMIG4evZL57B-49EtuhAYf0dnOGtoYFpBnxA/exec"

    func toggleDone(_ key: String) {
        if doneKeys.contains(key) {
            doneKeys.remove(key)
        } else {
            doneKeys.insert(key)
        }
        UserDefaults.standard.set(Array(doneKeys), forKey: "hw_done")
    }

    func refresh() async {
        guard let url = URL(string: endpoint) else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let arr = root["items"] as? [[String: Any]] else { return }

            var parsed: [HomeworkItem] = []
            for o in arr {
                let course = o["course"] as? String ?? ""
                let title = o["title"] as? String ?? ""
                let desc = o["description"] as? String ?? ""
                let due = o["due"] as? String ?? ""
                let link = o["link"] as? String ?? ""
                let grade = o["grade"] as? String ?? ""
                let maxPts = o["maxPoints"] as? String ?? ""

                var atts: [HomeworkAttachment] = []
                if let mats = o["materials"] as? [[String: Any]] {
                    for m in mats {
                        atts.append(HomeworkAttachment(
                            type: m["type"] as? String ?? "link",
                            title: m["title"] as? String ?? "Матеріал",
                            url: m["url"] as? String ?? "",
                            thumbUrl: m["thumb"] as? String ?? ""
                        ))
                    }
                }
                parsed.append(HomeworkItem(
                    course: course,
                    title: title,
                    description: desc,
                    due: due,
                    link: link,
                    grade: grade,
                    maxPoints: maxPts,
                    attachments: atts
                ))
            }
            self.items = parsed
        } catch {}
    }
}
