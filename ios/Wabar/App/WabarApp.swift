// نقطة بداية التطبيق والقائمة الرئيسية.
import SwiftUI

@main
struct WabarApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.layoutDirection, .rightToLeft)
                .preferredColorScheme(.dark)
                .statusBarHidden(true)
                .persistentSystemOverlays(.hidden)
        }
    }
}

struct RootView: View {
    @StateObject private var model = GameModel()
    @ObservedObject private var updater = UpdateChecker.shared
    @State private var playing = false
    @State private var showAbout = false
    @State private var hasSave = GameModel.hasSave

    var body: some View {
        ZStack {
            if playing {
                GameView(model: model) {
                    model.save()
                    Audio.shared.stopAll()
                    hasSave = GameModel.hasSave
                    playing = false
                }
                .transition(.opacity)
            } else {
                menu.transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.5), value: playing)
        .sheet(isPresented: $showAbout) { NavigationStack { AboutView() } }
        .sheet(item: $updater.available) { r in
            UpdateSheet(release: r, onLater: { updater.later() }, onUpdate: { updater.dismiss() })
        }
        .task { await updater.check() }
    }

    private var menu: some View {
        ZStack {
            Image(uiImage: UIImage(contentsOfFile: Bundle.main.path(forResource: "bg_ruins", ofType: "jpg") ?? "") ?? UIImage())
                .resizable().scaledToFill().ignoresSafeArea()
                .overlay(Color.black.opacity(0.55).ignoresSafeArea())
            VStack(spacing: 14) {
                Text(UIText.title).font(.system(size: 64, weight: .black, design: .serif))
                    .foregroundStyle(Color(red: 0.93, green: 0.82, blue: 0.62))
                    .shadow(color: .orange.opacity(0.4), radius: 12)
                Text(UIText.subtitle).font(.system(size: 15, weight: .medium)).foregroundStyle(.white.opacity(0.6))
                    .padding(.bottom, 10)
                if hasSave {
                    MenuButton(title: UIText.continueGame, primary: true) { model.start(fresh: false); playing = true }
                }
                MenuButton(title: UIText.newGame, primary: !hasSave) { model.start(fresh: true); playing = true }
                MenuButton(title: UIText.about, primary: false) { showAbout = true }
            }
        }
    }
}

struct MenuButton: View {
    let title: String
    let primary: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title).font(.system(size: 18, weight: .bold))
                .frame(width: 230, height: 46)
                .background(primary ? Color(red: 0.55, green: 0.33, blue: 0.14).opacity(0.85) : Color.white.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.15)))
                .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
    }
}
