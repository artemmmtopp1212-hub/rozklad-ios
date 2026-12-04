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

    var accent: Color {
        switch self {
        case .black: return .white
        case .graphite: return Color(hex: "D1D5DB")
        case .ice: return Color(hex: "64D2FF")
        case .emerald: return Color(hex: "30D158")
        case .violet: return Color(hex: "BF5AF2")
        case .ruby: return Color(hex: "FF453A")
        case .amber: return Color(hex: "FFD60A")
        case .sakura: return Color(hex: "FF6482")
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
    @AppStorage("theme_id") private var themeId: String = "black"
    @AppStorage("snow_on") private var snowOn: Bool = true
    @State private var currentTab: Int = 0
    @State private var selectedDay: Int = ScheduleData.defaultTodayIndex()
    @State private var showAllDays: Bool = false
    @State private var showQueueSheet: Bool = false

    private var theme: AppTheme { AppTheme(rawValue: themeId) ?? .black }

    var body: some View {
        ZStack {
            theme.bg.ignoresSafeArea()
            if snowOn { SnowOverlay().ignoresSafeArea() }

            VStack(spacing: 0) {
                TabView(selection: $currentTab) {
                    scheduleTab.tag(0)
                    dtekTab.tag(1)
                    settingsTab.tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                bottomBar
            }
        }
        .task { await dtek.refresh() }
        .sheet(isPresented: $showQueueSheet) {
            queuePickerSheet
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
            VStack(alignment: .leading, spacing: 16) {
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

                VStack(alignment: .leading, spacing: 12) {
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
                        .font(.custom("Inter", size: 24).weight(.bold))
                        .foregroundColor(.white)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(theme.card)
                .cornerRadius(20)

                VStack(alignment: .leading, spacing: 0) {
                    let cal = Calendar.current
                    let nowMin = cal.component(.hour, from: Date()) * 60 + cal.component(.minute, from: Date())
                    ForEach(dtek.timeline) { seg in
                        let isCurrent = nowMin >= seg.startMin && nowMin < seg.endMin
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
                    Divider().background(Color.white.opacity(0.12)).padding(.horizontal, 16).padding(.vertical, 8)
                    Text("◷  Графік оновлено о \(dtek.updatedAt.isEmpty ? "—" : dtek.updatedAt)")
                        .font(.custom("Inter", size: 12).weight(.medium))
                        .foregroundColor(Color(hex: "8E8E93"))
                        .padding(.horizontal, 18)
                        .padding(.bottom, 12)
                }
                .background(theme.card)
                .cornerRadius(20)

                Button {
                    Task { await dtek.refresh() }
                } label: {
                    Text("↻ Оновити графік зараз")
                        .font(.custom("Inter", size: 14).weight(.bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.white.opacity(0.14))
                        .clipShape(Capsule())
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
        .padding(6)
        .background(theme.card)
        .clipShape(Capsule())
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
    }

    private func navBtn(_ idx: Int, _ title: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.78)) {
                currentTab = idx
            }
        } label: {
            Text(title)
                .font(.custom("Inter", size: 13).weight(.bold))
                .foregroundColor(currentTab == idx ? .white : Color(hex: "8E8E93"))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(currentTab == idx ? Color.white.opacity(0.16) : Color.clear)
                .clipShape(Capsule())
        }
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
}

struct SnowOverlay: View {
    @State private var tick = 0.0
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
