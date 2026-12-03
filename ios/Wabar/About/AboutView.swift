// «حول اللعبة»: الإصدار ورقم البناء والمطوّر والسياسات والشكر والتراخيص.
import SwiftUI

struct AboutView: View {
    @ObservedObject private var updater = UpdateChecker.shared
    @Environment(\.dismiss) private var dismiss
    @State private var checking = false
    @State private var upToDate = false

    var body: some View {
        List {
            Section {
                VStack(spacing: 6) {
                    Text("وبار").font(.system(size: 40, weight: .black, design: .serif))
                    Text("لعبة رعب ونجاة جانبية، تبدأ من رحلة البحث عن وبار سنة ١٩٣٢.")
                        .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            Section("الإصدار") {
                LabeledContent("رقم الإصدار", value: UpdateChecker.currentVersion)
                LabeledContent("رقم البناء", value: "\(UpdateChecker.currentBuild)")
                Button {
                    Task {
                        checking = true; upToDate = false
                        UserDefaults.standard.removeObject(forKey: "skippedUpdateTag")
                        await updater.check()
                        checking = false
                        upToDate = updater.available == nil
                    }
                } label: {
                    HStack {
                        Text("تحقق من وجود تحديث")
                        Spacer()
                        if checking { ProgressView() } else if upToDate { Text("هذا آخر إصدار").foregroundStyle(.secondary) }
                    }
                }
                .disabled(checking)
            }
            Section("المطوّر") {
                Link(destination: URL(string: "https://github.com/za7ef")!) {
                    LabeledContent("GitHub", value: "za7ef")
                }
            }
            Section("السياسات") {
                NavigationLink("سياسة الاستخدام") { PolicyView(policy: .terms) }
                NavigationLink("سياسة الخصوصية") { PolicyView(policy: .privacy) }
            }
            Section {
                ForEach(Credit.all) { c in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(c.name).font(.subheadline.bold())
                        Text(c.detail).font(.footnote).foregroundStyle(.secondary)
                    }
                }
            } header: { Text("الشكر والتراخيص") } footer: {
                Text("Copyright © 2026 za7ef. اللعبة مفتوحة المصدر ومرخّصة بـ GPL-3.0.")
            }
        }
        .navigationTitle("حول اللعبة")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("تم") { dismiss() } } }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

struct Credit: Identifiable {
    let id = UUID()
    let name: String
    let detail: String

    static let all: [Credit] = [
        Credit(name: "الرسومات", detail: "كل رسومات اللعبة (الشخصيات والخلفيات والأغراض والأيقونة) مولّدة بالذكاء الاصطناعي خصيصًا لهالمشروع، وما فيها أي رسومات مأخوذة من ألعاب ثانية."),
        Credit(name: "الأصوات والموسيقى", detail: "كل الأصوات والموسيقى مولّدة بالحساب داخل المشروع (أداة tools/synth_audio.py)، بدون أي تسجيلات أو مقاطع من مصادر خارجية."),
        Credit(name: "أسطورة وبار والسعلوة", detail: "حكايات من التراث الشعبي العربي، ملكية عامة وما لها مؤلف معروف."),
        Credit(name: "رحلة فيلبي ١٩٣٢", detail: "حدث تاريخي حقيقي تبدأ منه القصة، والأحداث داخل اللعبة خيالية."),
        Credit(name: "SpriteKit و SwiftUI", detail: "أطر أبل المدمجة في iOS."),
    ]
}
