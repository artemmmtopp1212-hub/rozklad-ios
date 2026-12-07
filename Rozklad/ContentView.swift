import SwiftUI

enum AppTheme: String, CaseIterable, Identifiable {
    case black, graphite, ice, emerald, violet, ruby, amber, sakura
    var id: String { rawValue }

    var title: String {
        switch self {
        case .black: return "Чорне скло"
        case .graphite: return "Графіт"
        case .ice: return "Крижана ніч"
        case .emerald: return "Смарагд"
        case .violet: return "Пурпур"
        case .ruby: return "Рубін"
        case .amber: return "Золотий пісок"
        case .sakura: return "Сакура"
        }
    }

    var bg: Color {
        switch self {
        case .black: return Color(hex: "000000")
        case .graphite: return Color(hex: "0B0C10")
        case .ice: return Color(hex: "050A14")
        case .emerald: return Color(hex: "040E0A")
        case .violet: return Color(hex: "0A0612")
        case .ruby: return Color(hex: "120508")
        case .amber: return Color(hex: "110B03")
        case .sakura: return Color(hex: "12060D")
        }
    }

    var card: Color {
        switch self {
        case .black: return Color(hex: "141417")
        case .graphite: return Color(hex: "1A1C23")
        case .ice: return Color(hex: "101B2E")
        case .emerald: return Color(hex: "0E221A")
        case .violet: return Color(hex: "1B122C")
        case .ruby: return Color(hex: "260D14")
        case .amber: return Color(hex: "241908")
        case .sakura: return Color(hex: "25101D")
        }
    }
}

extension Color {
    init(hex: String) {
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255.0
        let g = Double((int >> 8) & 0xFF) / 255.0
        let b = Double(int & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}

struct ContentView: View {
    @StateObject private var dtek = DtekViewModel()
    @StateObject private var hw = HomeworkViewModel()
    @AppStorage("theme_id") private var themeId: String = "black"
    @AppStorage("snow_on") private var snowOn: Bool = true

    @State private var currentTab: Int = 0
    @State private var selectedDay: Int = ScheduleData.defaultTodayIndex()
    @State private var showAllDays: Bool = false
    @State private var dtekTomorrow: Bool = false
    @State private var hwFilter: String = "Всі"

    @State private var showQueueSheet: Bool = false
    @State private var showCourseSheet: Bool = false
    @State private var selectedHw: HomeworkItem? = nil
    @State private var updateVersion: String? = nil
    @State private var updateUrl: URL? = nil

    private var theme: AppTheme { AppTheme(rawValue: themeId) ?? .black }

    var body: some View {
        ZStack {
            theme.bg.ignoresSafeArea()
            if snowOn { SnowOverlay().ignoresSafeArea() }

            VStack(spacing: 0) {
                if let ver = updateVersion, let url = updateUrl {
                    HStack(spacing: 10) {
                        Text("✦ Оновлення \(ver)")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.white)
                        Spacer()
                        Button("Оновити") {
                            UIApplication.shared.open(url)
                        }
                        .font(.system(size: 12, weight: .bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color(hex: "3A7BFF"))
                        .foregroundColor(.white)
                        .clipShape(Capsule())

                        Button {
                            updateVersion = nil
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(Color(hex: "8E8E93"))
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(theme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(.horizontal, 14)
                    .padding(.top, 6)
                }

                TabView(selection: $currentTab) {
                    scheduleTab.tag(0)
                    dtekTab.tag(1)
                    settingsTab.tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                bottomBar
            }
        }
        .task {
            await dtek.refresh()
            await hw.refresh()
            await checkForUpdate()
        }
        .sheet(isPresented: $showQueueSheet) { queuePickerSheet }
        .sheet(isPresented: $showCourseSheet) { courseFilterSheet }
        .sheet(item: $selectedHw) { item in homeworkDetailSheet(item) }
    }

    private func checkForUpdate() async {
        guard let url = URL(string: "https://api.github.com/repos/artemmmtopp1212-hub/rozklad-ios/releases/latest") else { return }
        var req = URLRequest(url: url)
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let tag = json["tag_name"] as? String else { return }
        let remoteVer = tag.trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
        let localVer = (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "1.0"
        if remoteVer != localVer && remoteVer.compare(localVer, options: .numeric) == .orderedDescending {
            var ipaUrlStr = json["html_url"] as? String ?? ""
            if let assets = json["assets"] as? [[String: Any]],
               let ipa = assets.first(where: { ($0["name"] as? String)?.hasSuffix(".ipa") == true }),
               let dl = ipa["browser_download_url"] as? String {
                ipaUrlStr = dl
            }
            if let targetUrl = URL(string: ipaUrlStr) {
                await MainActor.run {
                    self.updateVersion = tag
                    self.updateUrl = targetUrl
                }
            }
        }
    }

    private var scheduleTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("✦ Розклад")
                            .font(.custom("Inter", size: 26).weight(.bold))
                            .foregroundColor(.white)
                        Text(ScheduleData.days[selectedDay].fullName)
                            .font(.custom("Inter", size: 13).weight(.semibold))
                            .foregroundColor(Color(hex: "8E8E93"))
                    }
                    Spacer()
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                            showAllDays.toggle()
                        }
                    } label: {
                        Text(showAllDays ? "По днях" : "Всі дні")
                            .font(.custom("Inter", size: 12).weight(.bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color.white.opacity(0.08))
                            .clipShape(Capsule())
                    }
                }

                if !showAllDays {
                    HStack(spacing: 4) {
                        ForEach(0..<5, id: \.self) { idx in
                            Button {
                                withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                                    selectedDay = idx
                                }
                            } label: {
                                Text(ScheduleData.days[idx].shortName)
                                    .font(.custom("Inter", size: 13).weight(.bold))
                                    .foregroundColor(selectedDay == idx ? .white : Color(hex: "8E8E93"))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 9)
                                    .background(selectedDay == idx ? Color.white.opacity(0.16) : Color.clear)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                    .padding(4)
                    .background(Color.white.opacity(0.06))
                    .clipShape(Capsule())
                }

                let isEven = ScheduleData.isEvenDay()
                if showAllDays {
                    ForEach(0..<5, id: \.self) { dIdx in
                        Text(ScheduleData.days[dIdx].fullName)
                            .font(.custom("Inter", size: 15).weight(.bold))
                            .foregroundColor(dIdx == ScheduleData.defaultTodayIndex() ? Color(hex: "30D158") : Color(hex: "8E8E93"))
                            .padding(.top, dIdx == 0 ? 4 : 12)
                        ForEach(Array(ScheduleData.days[dIdx].lessons.enumerated()), id: \.offset) { idx, item in
                            lessonRow(idx: idx, title: item.resolve(isEvenDay: isEven))
                        }
                    }
                } else {
                    ForEach(Array(ScheduleData.days[selectedDay].lessons.enumerated()), id: \.offset) { idx, item in
                        lessonRow(idx: idx, title: item.resolve(isEvenDay: isEven))
                    }
                }

                ShareLink(item: shareScheduleText()) {
                    Text("↗ Поділитися розкладом")
                        .font(.custom("Inter", size: 14).weight(.bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(theme.card)
                        .cornerRadius(16)
                }
            }
            .padding(20)
        }
    }

    private func lessonRow(idx: Int, title: String) -> some View {
        let bell = ScheduleData.bells[idx]
        return HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(bell.start).foregroundColor(.white)
                Text(bell.end).foregroundColor(Color(hex: "8E8E93"))
            }
            .font(.custom("Inter", size: 12).weight(.semibold))
            .frame(width: 48, alignment: .leading)

            Text(title)
                .font(.custom("Inter", size: 16).weight(.bold))
                .foregroundColor(.white)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .background(theme.card)
        .cornerRadius(16)
    }

    private var dtekTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("◆")
                        .font(.system(size: 18, weight: .bold))
                        .frame(width: 36, height: 36)
                        .background(Color(hex: "FF9500"))
                        .foregroundColor(.white)
                        .cornerRadius(11)
                    Text("Світло")
                        .font(.custom("Inter", size: 24).weight(.bold))
                        .foregroundColor(.white)
                    Spacer()
                    Button { showQueueSheet = true } label: {
                        Text("Черга \(dtek.selectedQueue) ▾")
                            .font(.custom("Inter", size: 13).weight(.bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color.white.opacity(0.08))
                            .clipShape(Capsule())
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 14) {
                        Text("◈")
                            .font(.system(size: 20, weight: .bold))
                            .frame(width: 46, height: 46)
                            .background(Color(hex: "FF9500"))
                            .foregroundColor(.white)
                            .cornerRadius(14)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(dtek.statusTitle)
                                .font(.custom("Inter", size: 17).weight(.bold))
                                .foregroundColor(dtek.isOutageNow ? Color(hex: "FF453A") : .white)
                            Text("Дніпропетровська обл. (ДТЕК)")
                                .font(.custom("Inter", size: 12).weight(.medium))
                                .foregroundColor(Color(hex: "8E8E93"))
                        }
                    }
                    Text(dtek.countdownLabel)
                        .font(.custom("Inter", size: 14).weight(.medium))
                        .foregroundColor(Color(hex: "8E8E93"))
                    Text("◆ \(dtek.countdownValue)")
                        .font(.custom("Inter", size: 22).weight(.bold))
                        .foregroundColor(.white)

                    ProgressView(value: dtek.currentProgress)
                        .tint(Color(hex: "FF9500"))
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(theme.card)
                .cornerRadius(20)

                HStack(spacing: 4) {
                    Button {
                        withAnimation { dtekTomorrow = false }
                    } label: {
                        Text("Сьогодні")
                            .font(.custom("Inter", size: 13).weight(.bold))
                            .foregroundColor(!dtekTomorrow ? .white : Color(hex: "8E8E93"))
                            .frame(maxWidth: .infinity).padding(.vertical, 8)
                            .background(!dtekTomorrow ? Color.white.opacity(0.16) : Color.clear)
                            .clipShape(Capsule())
                    }
                    Button {
                        withAnimation { dtekTomorrow = true }
                    } label: {
                        Text("Завтра")
                            .font(.custom("Inter", size: 13).weight(.bold))
                            .foregroundColor(dtekTomorrow ? .white : Color(hex: "8E8E93"))
                            .frame(maxWidth: .infinity).padding(.vertical, 8)
                            .background(dtekTomorrow ? Color.white.opacity(0.16) : Color.clear)
                            .clipShape(Capsule())
                    }
                }
                .padding(4)
                .background(Color.white.opacity(0.06))
                .clipShape(Capsule())

                let activeTl = dtekTomorrow ? dtek.tomorrowTimeline : dtek.timeline
                VStack(alignment: .leading, spacing: 0) {
                    let cal = Calendar.current
                    let nowMin = cal.component(.hour, from: Date()) * 60 + cal.component(.minute, from: Date())
                    if activeTl.isEmpty {
                        Text("Графік на завтра ще не опублікований")
                            .font(.custom("Inter", size: 14).weight(.medium))
                            .foregroundColor(Color(hex: "8E8E93"))
                            .padding(18)
                    } else {
                        ForEach(activeTl) { seg in
                            let isCurrent = !dtekTomorrow && nowMin >= seg.startMin && nowMin < seg.endMin
                            HStack {
                                Text(seg.isOn ? "" : "✕")
                                    .frame(width: 24, alignment: .leading)
                                    .foregroundColor(Color(hex: "8E8E93"))
                                Spacer()
                                Text("\(seg.startText) - \(seg.endText)")
                                    .font(.custom("Inter", size: 15).weight(.semibold))
                                    .foregroundColor(seg.isOn ? Color(hex: "FF9500") : Color(hex: "8E8E93"))
                                Spacer()
                                Text(seg.durationText)
                                    .font(.custom("Inter", size: 14).weight(.semibold))
                                    .foregroundColor(Color(hex: "8E8E93"))
                                    .frame(width: 68, alignment: .trailing)
                            }
                            .padding(.horizontal, 18)
                            .padding(.vertical, 11)
                            .background(isCurrent ? Color(hex: "262629") : Color.clear)
                        }
                    }
                    Divider().background(Color.white.opacity(0.12)).padding(.horizontal, 16).padding(.vertical, 8)
                    Text("◷  Графік оновлено о \(dtek.updatedAt.isEmpty ? "—" : dtek.updatedAt)")
                        .font(.custom("Inter", size: 12).weight(.medium))
                        .foregroundColor(Color(hex: "8E8E93"))
                        .padding(.horizontal, 18)
                        .padding(.bottom, 12)
                }
                .background(theme.card)
                .cornerRadius(20)

                ShareLink(item: shareDtekText()) {
                    Text("↗ Поділитися графіком світла")
                        .font(.custom("Inter", size: 14).weight(.bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(theme.card)
                        .cornerRadius(16)
                }
            }
            .padding(20)
        }
    }

    private var homeworkTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("◈ Домашка")
                        .font(.custom("Inter", size: 26).weight(.bold))
                        .foregroundColor(.white)
                    Spacer()
                    Button { showCourseSheet = true } label: {
                        Text(hwFilter == "Всі" ? "Всі ▾" : "\(String(hwFilter.prefix(10))) ▾")
                            .font(.custom("Inter", size: 12).weight(.bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(Color.white.opacity(0.08))
                            .clipShape(Capsule())
                    }
                    ShareLink(item: shareHwText()) {
                        Text("↗")
                            .font(.custom("Inter", size: 14).weight(.bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(Color.white.opacity(0.08))
                            .clipShape(Capsule())
                    }
                    Button { Task { await hw.refresh() } } label: {
                        Text("↻")
                            .font(.custom("Inter", size: 14).weight(.bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(Color.white.opacity(0.08))
                            .clipShape(Capsule())
                    }
                }

                let filtered = hwFilter == "Всі" ? hw.items : hw.items.filter { $0.course == hwFilter }
                if filtered.isEmpty {
                    Text(hw.isLoading ? "Завантаження завдань..." : "Немає завдань")
                        .font(.custom("Inter", size: 14).weight(.medium))
                        .foregroundColor(Color(hex: "8E8E93"))
                        .padding(.top, 16)
                } else {
                    ForEach(filtered.prefix(40)) { item in
                        let done = hw.doneKeys.contains(item.uniqueKey)
                        Button { selectedHw = item } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(done ? "✓  \(item.course)" : item.course)
                                        .font(.custom("Inter", size: 12).weight(.bold))
                                        .foregroundColor(done ? Color(hex: "30D158") : Color(hex: "FF9500"))
                                    Spacer()
                                    if !item.grade.isEmpty {
                                        Text(item.maxPoints.isEmpty ? "★ \(item.grade)" : "★ \(item.grade)/\(item.maxPoints)")
                                            .font(.custom("Inter", size: 11).weight(.bold))
                                            .foregroundColor(Color(hex: "30D158"))
                                    }
                                    if !item.due.isEmpty {
                                        Text("до \(item.due)")
                                            .font(.custom("Inter", size: 11).weight(.bold))
                                            .foregroundColor(Color(hex: "8E8E93"))
                                    }
                                }
                                Text(item.title)
                                    .font(.custom("Inter", size: 15).weight(.bold))
                                    .foregroundColor(.white)
                                    .multilineTextAlignment(.leading)
                                    .lineLimit(2)
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(theme.card)
                            .cornerRadius(18)
                            .opacity(done ? 0.55 : 1.0)
                        }
                    }
                }
            }
            .padding(20)
        }
    }

    private var settingsTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("⚙ Налаштування")
                    .font(.custom("Inter", size: 26).weight(.bold))
                    .foregroundColor(.white)

                Text("Тема оформлення")
                    .font(.custom("Inter", size: 13).weight(.semibold))
                    .foregroundColor(Color(hex: "8E8E93"))
                    .padding(.top, 8)

                ForEach(AppTheme.allCases) { t in
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            themeId = t.rawValue
                        }
                    } label: {
                        HStack {
                            Text(t == theme ? "✓  \(t.title)" : "◈  \(t.title)")
                                .font(.custom("Inter", size: 14).weight(.bold))
                                .foregroundColor(t == theme ? .white : Color(hex: "AEAEB2"))
                            Spacer()
                        }
                        .padding(14)
                        .background(t == theme ? Color.white.opacity(0.14) : t.card)
                        .cornerRadius(16)
                    }
                }

                Toggle(isOn: $snowOn) {
                    Text("✦ Сніг у додатку")
                        .font(.custom("Inter", size: 14).weight(.bold))
                        .foregroundColor(.white)
                }
                .padding(14)
                .background(theme.card)
                .cornerRadius(16)

                ShareLink(item: shareTomorrowDigest()) {
                    Text("↗ Поділитися всім на завтра")
                        .font(.custom("Inter", size: 14).weight(.bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(14)
                        .background(theme.card)
                        .cornerRadius(16)
                }
            }
            .padding(20)
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 4) {
            navBtn(0, "✦ Розклад")
            navBtn(1, "◆ Світло")
            navBtn(2, "⚙ Меню")
        }
        .padding(5)
        .background(theme.card)
        .clipShape(Capsule())
        .padding(.horizontal, 14)
        .padding(.bottom, 10)
    }

    private func navBtn(_ idx: Int, _ title: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.78)) {
                currentTab = idx
            }
        } label: {
            Text(title)
                .font(.custom("Inter", size: 12).weight(.bold))
                .lineLimit(1)
                .foregroundColor(currentTab == idx ? .white : Color(hex: "8E8E93"))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(currentTab == idx ? Color.white.opacity(0.16) : Color.clear)
                .clipShape(Capsule())
        }
    }

    private func homeworkDetailSheet(_ item: HomeworkItem) -> some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text(item.course)
                            .font(.custom("Inter", size: 14).weight(.bold))
                            .foregroundColor(Color(hex: "FF9500"))
                        Spacer()
                        if !item.grade.isEmpty || !item.maxPoints.isEmpty {
                            Text(!item.grade.isEmpty ? "★ \(item.grade)/\(item.maxPoints)" : "Макс: \(item.maxPoints)")
                                .font(.custom("Inter", size: 13).weight(.bold))
                                .foregroundColor(Color(hex: "30D158"))
                        }
                    }
                    Text(item.title)
                        .font(.custom("Inter", size: 17).weight(.bold))
                        .foregroundColor(.white)
                    if !item.description.isEmpty {
                        Text(item.description)
                            .font(.custom("Inter", size: 14).weight(.regular))
                            .foregroundColor(Color(hex: "D1D5DB"))
                    }
                    ForEach(item.attachments) { att in
                        Link(destination: URL(string: att.url) ?? URL(string: "https://classroom.google.com")!) {
                            VStack(alignment: .leading, spacing: 8) {
                                if let tUrl = URL(string: att.thumbUrl), !att.thumbUrl.isEmpty {
                                    AsyncImage(url: tUrl) { img in
                                        img.resizable().scaledToFill()
                                    } placeholder: {
                                        Color.white.opacity(0.08)
                                    }
                                    .frame(height: 150)
                                    .clipped()
                                    .cornerRadius(12)
                                }
                                Text("▶ \(att.title)")
                                    .font(.custom("Inter", size: 13).weight(.bold))
                                    .foregroundColor(.white)
                            }
                            .padding(12)
                            .background(Color.white.opacity(0.08))
                            .cornerRadius(14)
                        }
                    }
                    HStack {
                        Button {
                            hw.toggleDone(item.uniqueKey)
                            selectedHw = nil
                        } label: {
                            Text(hw.doneKeys.contains(item.uniqueKey) ? "✕ Не зроблено" : "✓ Зроблено")
                                .font(.custom("Inter", size: 13).weight(.bold))
                                .padding(.horizontal, 14).padding(.vertical, 10)
                                .background(Color.white.opacity(0.12))
                                .clipShape(Capsule())
                        }
                        Spacer()
                        Button {
                            UIPasteboard.general.string = "\(item.title)\n\n\(item.description)"
                            selectedHw = nil
                        } label: {
                            Text("⎘ Копіювати")
                                .font(.custom("Inter", size: 13).weight(.bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 16).padding(.vertical, 10)
                                .background(Color(hex: "FF9500"))
                                .clipShape(Capsule())
                        }
                    }
                }
                .padding(20)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(.dark)
    }

    private var queuePickerSheet: some View {
        NavigationView {
            List(dtek.groups, id: \.self) { g in
                Button {
                    dtek.selectQueue(g)
                    showQueueSheet = false
                } label: {
                    HStack {
                        Text(g.hasPrefix("100") ? "ЦЕК \(g.dropFirst(3))" : "Черга \(g)")
                            .foregroundColor(.white)
                        Spacer()
                        if g == dtek.selectedQueue { Text("✓").foregroundColor(.orange) }
                    }
                }
            }
            .navigationTitle("Черга ДТЕК")
        }
        .preferredColorScheme(.dark)
    }

    private var courseFilterSheet: some View {
        let courses = ["Всі"] + Array(Set(hw.items.map { $0.course }.filter { !$0.isEmpty })).sorted()
        return NavigationView {
            List(courses, id: \.self) { c in
                Button {
                    hwFilter = c
                    showCourseSheet = false
                } label: {
                    HStack {
                        Text(c).foregroundColor(.white)
                        Spacer()
                        if c == hwFilter { Text("✓").foregroundColor(.orange) }
                    }
                }
            }
            .navigationTitle("Предмет")
        }
        .preferredColorScheme(.dark)
    }

    private func shareScheduleText() -> String {
        let isEven = ScheduleData.isEvenDay()
        let d = ScheduleData.days[selectedDay]
        var s = "✦ Розклад · \(d.fullName)\n\n"
        for (i, l) in d.lessons.enumerated() {
            s += "\(i + 1). \(ScheduleData.bells[i].start) — \(l.resolve(isEvenDay: isEven))\n"
        }
        return s
    }

    private func shareDtekText() -> String {
        let tl = dtekTomorrow ? dtek.tomorrowTimeline : dtek.timeline
        var s = "◆ ДТЕК · Черга \(dtek.selectedQueue) (\(dtekTomorrow ? "Завтра" : "Сьогодні"))\n\n"
        for seg in tl {
            s += "\(seg.isOn ? "✦ Світло є" : "✕ Вимкнення"): \(seg.startText) - \(seg.endText) (\(seg.durationText))\n"
        }
        return s
    }

    private func shareHwText() -> String {
        let filtered = hwFilter == "Всі" ? hw.items : hw.items.filter { $0.course == hwFilter }
        var s = "◈ Домашні завдання\n\n"
        for (i, item) in filtered.prefix(15).enumerated() {
            s += "\(i + 1). [\(item.course)] \(item.title)\n"
        }
        return s
    }

    private func shareTomorrowDigest() -> String {
        return shareScheduleText() + "\n" + shareDtekText()
    }
}

struct SnowOverlay: View {
    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { ctx, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                for i in 0..<45 {
                    let seed = Double(i) * 13.37
                    let x = (sin(seed) * 0.5 + 0.5) * size.width + sin(t * 0.8 + seed) * 12
                    let speed = 24.0 + Double(i % 5) * 8.0
                    let y = ((t * speed + seed * 37.0).truncatingRemainder(dividingBy: size.height + 20)) - 10
                    let r = 1.2 + Double(i % 3) * 0.7
                    ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r * 2)), with: .color(.white.opacity(0.45)))
                }
            }
        }
        .allowsHitTesting(false)
    }
}
