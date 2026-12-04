import Foundation

struct LessonItem: Identifiable {
    let id = UUID()
    let subject: String?
    let even: String?
    let odd: String?

    init(_ subject: String) {
        self.subject = subject
        self.even = nil
        self.odd = nil
    }

    init(even: String, odd: String) {
        self.subject = nil
        self.even = even
        self.odd = odd
    }

    func resolve(isEvenDay: Bool) -> String {
        if let even = even, let odd = odd {
            return isEvenDay ? even : odd
        }
        return subject ?? ""
    }
}

struct DaySchedule {
    let shortName: String
    let fullName: String
    let lessons: [LessonItem]
}

struct BellSlot {
    let start: String
    let end: String

    var startMinutes: Int { toMinutes(start) }
    var endMinutes: Int { toMinutes(end) }

    private func toMinutes(_ hhmm: String) -> Int {
        let p = hhmm.split(separator: ":").compactMap { Int($0) }
        return p.count == 2 ? p[0] * 60 + p[1] : 0
    }
}

enum ScheduleData {
    static let bells: [BellSlot] = [
        BellSlot(start: "08:30", end: "09:10"),
        BellSlot(start: "09:20", end: "10:00"),
        BellSlot(start: "10:10", end: "10:50"),
        BellSlot(start: "11:00", end: "11:40"),
        BellSlot(start: "11:50", end: "12:30"),
        BellSlot(start: "12:40", end: "13:20"),
        BellSlot(start: "13:30", end: "14:10"),
        BellSlot(start: "14:15", end: "14:55")
    ]

    static let days: [DaySchedule] = [
        DaySchedule(shortName: "Пн", fullName: "Понеділок", lessons: [
            LessonItem("Алгебра"),
            LessonItem("Мистецтво"),
            LessonItem(even: "Мистецтво", odd: "Історія України"),
            LessonItem("Історія України"),
            LessonItem("Фізкультура"),
            LessonItem("Біологія"),
            LessonItem("Укр. мова")
        ]),
        DaySchedule(shortName: "Вт", fullName: "Вівторок", lessons: [
            LessonItem("Хімія"),
            LessonItem("Геометрія"),
            LessonItem("Зарубіжна літ."),
            LessonItem("Всесвітня історія"),
            LessonItem("Англ. мова"),
            LessonItem("Фізика"),
            LessonItem("Укр. мова")
        ]),
        DaySchedule(shortName: "Ср", fullName: "Середа", lessons: [
            LessonItem("Укр. літ"),
            LessonItem("Фізкультура"),
            LessonItem("Англ. мова"),
            LessonItem("Англ. мова"),
            LessonItem("Фізика"),
            LessonItem("Географія"),
            LessonItem(even: "ЗБД", odd: "Фін. грамотність")
        ]),
        DaySchedule(shortName: "Чт", fullName: "Четвер", lessons: [
            LessonItem("Хімія"),
            LessonItem(even: "Правознавство", odd: "Гром. освіта"),
            LessonItem("Алгебра"),
            LessonItem("Геометрія"),
            LessonItem("Фізкультура"),
            LessonItem("Англ. мова"),
            LessonItem("Технології"),
            LessonItem("Технології")
        ]),
        DaySchedule(shortName: "Пт", fullName: "П'ятниця", lessons: [
            LessonItem("Алгебра"),
            LessonItem("Інформатика"),
            LessonItem(even: "Інформатика", odd: "Зарубіжна літ."),
            LessonItem("Біологія"),
            LessonItem("Фізика"),
            LessonItem("Укр. мова"),
            LessonItem("Укр. літ")
        ])
    ]

    static func defaultTodayIndex() -> Int {
        let wd = Calendar.current.component(.weekday, from: Date()) // 1=Sun, 2=Mon..7=Sat
        let monZero = (wd + 5) % 7
        return min(max(monZero, 0), 4)
    }

    static func isEvenDay() -> Bool {
        let day = Calendar.current.component(.day, from: Date())
        return day % 2 == 0
    }
}
