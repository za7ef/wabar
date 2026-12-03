// نصوص اللعبة: لهجة بدوية نجدية قديمة تناسب الثلاثينات، مختصرة ومقروءة.
// أي سطر هنا مسودة تحتاج موافقة صاحب المشروع قبل اعتمادها.
import Foundation

struct Line: Equatable {
    let speaker: String
    let text: String
    var duration: Double { max(2.4, Double(text.count) * 0.075) }
}

enum Speaker {
    static let hero = "الدليل"
    static let narrator = "الراوي"
}

enum Story {
    static let intro: [Line] = [
        Line(speaker: Speaker.narrator, text: "سنة ١٩٣٢، دخل فيلبي الربع الخالي يدوّر مدينة يسمّونها وبار."),
        Line(speaker: Speaker.hero, text: "يقولون وبار مدفونة تحت ذا الرمل... وش اللي ينتظرنا فيها؟"),
    ]
    static let water = [Line(speaker: Speaker.hero, text: "قربة ماي. الحمد لله.")]
    static let bullets = [Line(speaker: Speaker.hero, text: "رصاص أم خمس.")]
    static let oil = [Line(speaker: Speaker.hero, text: "زيت للفانوس.")]
    static let enterTunnel = [Line(speaker: Speaker.hero, text: "ظلمة... الله يستر.")]
    static let ghoulSeen = [Line(speaker: Speaker.hero, text: "السعلوة!")]
    static let ghoulDead = [Line(speaker: Speaker.hero, text: "راحت.")]
    static let stormStart = [Line(speaker: Speaker.hero, text: "عجاج!")]
    static let thirsty = [Line(speaker: Speaker.hero, text: "عطشت... لازم أشرب.")]
    static let noWater = [Line(speaker: Speaker.hero, text: "ما معي ماي.")]
    static let lanternEmpty = [Line(speaker: Speaker.hero, text: "خلص زيت الفانوس.")]
    static let endOfSlice = [Line(speaker: Speaker.narrator, text: "نهاية النسخة التجريبية.")]
}

enum UIText {
    static let title = "وبار"
    static let subtitle = "النسخة التجريبية"
    static let newGame = "ابدأ"
    static let continueGame = "كمّل"
    static let about = "حول اللعبة"
    static let areaRuins = "وبار"
    static let areaTunnel = "الأنفاق"
    static let promptPick = "خذ"
    static let promptWell = "انزل"
    static let promptExit = "اطلع"
    static let promptEnd = "كمّل"
    static let died = "طحت..."
    static let retry = "ارجع من آخر حفظ"
    static let menu = "القائمة"
    static let paused = "وقفة"
    static let resume = "كمّل"
    static let saved = "انحفظت"
}
