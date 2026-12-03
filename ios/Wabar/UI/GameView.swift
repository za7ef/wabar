// شاشة اللعب: المشهد، والمؤشرات، والترجمة السفلية، وأزرار اللمس.
import SwiftUI
import SpriteKit

struct GameView: View {
    @ObservedObject var model: GameModel
    let onExit: () -> Void
    @State private var scene: GameScene?
    @Environment(\.scenePhase) private var phase

    private var fps: Int { UIScreen.main.maximumFramesPerSecond }

    var body: some View {
        ZStack {
            if let scene {
                SpriteView(scene: scene, preferredFramesPerSecond: fps, options: [.ignoresSiblingOrder])
                    .id(ObjectIdentifier(scene))
                    .ignoresSafeArea()
            }
            Color.red.opacity(model.hurtFlash * 0.35).ignoresSafeArea().allowsHitTesting(false)

            VStack(spacing: 0) {
                HUDBar(model: model)
                Spacer()
                SubtitleView(line: model.subtitle).onTapGesture { model.skipLine() }
                    .padding(.bottom, 6)
                Controls(model: model)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)

            if let a = model.areaBanner {
                Text(a).font(.system(size: 34, weight: .heavy, design: .serif))
                    .foregroundStyle(Color(red: 0.93, green: 0.82, blue: 0.62))
                    .shadow(color: .black, radius: 8)
                    .transition(.opacity).allowsHitTesting(false)
            }
            if let t = model.toast {
                VStack { Text(t).font(.system(size: 13, weight: .semibold)).padding(.horizontal, 12).padding(.vertical, 6)
                    .background(.black.opacity(0.6), in: Capsule()).foregroundStyle(.white).padding(.top, 50); Spacer() }
                    .allowsHitTesting(false)
            }
            if model.paused { PauseOverlay(model: model, onExit: onExit) }
            if model.dead { DeadOverlay(model: model, onRetry: retry, onExit: onExit) }
        }
        .animation(.easeInOut(duration: 0.4), value: model.areaBanner)
        .animation(.easeInOut(duration: 0.25), value: model.subtitle)
        .onAppear(perform: makeScene)
        .onChange(of: model.hurtFlash) { _, v in
            if v > 0 { withAnimation(.easeOut(duration: 0.5)) { model.hurtFlash = 0 } }
        }
        .onChange(of: model.paused) { _, p in
            scene?.isPaused = p
            Audio.shared.pauseAll(p)
        }
        .onChange(of: phase) { _, p in
            if p != .active { model.save(); model.paused = true }
        }
    }

    private func makeScene() {
        let s = GameScene(size: CGSize(width: 1280, height: 720))
        s.model = model
        model.scene = s
        scene = s
    }

    private func retry() {
        Audio.shared.stopAll()
        model.start(fresh: false)
        makeScene()
    }
}

// MARK: المؤشرات
struct HUDBar: View {
    @ObservedObject var model: GameModel
    var body: some View {
        let d = model.data
        HStack(spacing: 14) {
            HStack(spacing: 3) {
                ForEach(0..<GameModel.maxHP, id: \.self) { i in
                    Image(systemName: i < d.hp ? "heart.fill" : "heart")
                        .font(.system(size: 13)).foregroundStyle(Color(red: 0.75, green: 0.2, blue: 0.18))
                }
            }
            Meter(icon: "drop.fill", value: d.water / 100, color: Color(red: 0.4, green: 0.65, blue: 0.85), extra: "×\(d.waterBags)")
            Meter(icon: "flame.fill", value: d.oil / 100, color: Color(red: 0.95, green: 0.65, blue: 0.25), extra: nil)
            HStack(spacing: 4) {
                Image(systemName: "circle.grid.cross.fill").font(.system(size: 11))
                Text("\(d.mag)/\(d.reserve)").font(.system(size: 13, weight: .bold).monospacedDigit())
                    .environment(\.layoutDirection, .leftToRight)
            }.foregroundStyle(.white.opacity(0.85))
            Spacer()
            Button { model.save(showToast: true); model.paused = true } label: {
                Image(systemName: "pause.fill").font(.system(size: 15)).padding(9)
                    .background(.black.opacity(0.4), in: Circle()).foregroundStyle(.white.opacity(0.85))
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
    }
}

struct Meter: View {
    let icon: String
    let value: Double
    let color: Color
    let extra: String?
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: icon).font(.system(size: 11)).foregroundStyle(color)
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.12))
                Capsule().fill(color).frame(width: 70 * max(0, min(1, value)))
            }
            .frame(width: 70, height: 6)
            .environment(\.layoutDirection, .leftToRight)
            if let extra { Text(extra).font(.system(size: 11, weight: .semibold)).foregroundStyle(.white.opacity(0.8)) }
        }
    }
}

// MARK: الترجمة السفلية
struct SubtitleView: View {
    let line: Line?
    var body: some View {
        Group {
            if let l = line {
                VStack(spacing: 3) {
                    Text(l.speaker).font(.system(size: 13, weight: .bold))
                        .foregroundStyle(l.speaker == Speaker.narrator ? Color.white.opacity(0.6) : Color(red: 0.95, green: 0.75, blue: 0.45))
                    Text(l.text).font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                        .shadow(color: .black, radius: 2, x: 0, y: 1)
                }
                .padding(.horizontal, 18).padding(.vertical, 9)
                .background(Color.black.opacity(0.62), in: RoundedRectangle(cornerRadius: 10))
                .frame(maxWidth: 620)
                .id(l.text)
                .transition(.opacity)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

// MARK: أزرار اللمس
struct Controls: View {
    @ObservedObject var model: GameModel
    var body: some View {
        // الأزرار مرتّبة يدويًا: الحركة يسار الشاشة، والأفعال يمينها، بغض النظر عن اتجاه الواجهة
        HStack(alignment: .bottom) {
            HStack(spacing: 14) {
                HoldButton(icon: "chevron.left") { model.moveDir = $0 ? -1 : (model.moveDir == -1 ? 0 : model.moveDir) }
                HoldButton(icon: "chevron.right") { model.moveDir = $0 ? 1 : (model.moveDir == 1 ? 0 : model.moveDir) }
            }
            Spacer()
            if let p = model.prompt {
                Button { model.interact() } label: {
                    Text(p).font(.system(size: 17, weight: .bold)).padding(.horizontal, 22).padding(.vertical, 12)
                        .background(Color(red: 0.55, green: 0.33, blue: 0.14).opacity(0.85), in: Capsule())
                        .foregroundStyle(.white)
                }.buttonStyle(.plain)
            }
            Spacer()
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    ActionButton(icon: model.lanternOn ? "lamp.desk.fill" : "lamp.desk", size: 44) { model.toggleLantern() }
                    ActionButton(icon: "drop.fill", size: 44) { model.drink() }
                    ActionButton(icon: "arrow.triangle.2.circlepath", size: 44) { model.reload() }
                }
                HStack(spacing: 12) {
                    ActionButton(icon: "scissors", size: 58) { model.stab() }
                    ActionButton(icon: "scope", size: 70) { model.fire() }
                }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .padding(.horizontal, 14)
    }
}

struct HoldButton: View {
    let icon: String
    let onChange: (Bool) -> Void
    @State private var down = false
    var body: some View {
        Image(systemName: icon).font(.system(size: 26, weight: .bold))
            .frame(width: 74, height: 74)
            .background(Color.white.opacity(down ? 0.25 : 0.1), in: Circle())
            .foregroundStyle(.white.opacity(0.85))
            .contentShape(Circle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { _ in if !down { down = true; onChange(true) } }
                .onEnded { _ in down = false; onChange(false) })
    }
}

struct ActionButton: View {
    let icon: String
    let size: CGFloat
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: size * 0.38, weight: .semibold))
                .frame(width: size, height: size)
                .background(Color.white.opacity(0.1), in: Circle())
                .overlay(Circle().stroke(Color.white.opacity(0.15)))
                .foregroundStyle(.white.opacity(0.85))
        }
        .buttonStyle(.plain)
    }
}

// MARK: الوقفة والموت
struct PauseOverlay: View {
    @ObservedObject var model: GameModel
    let onExit: () -> Void
    var body: some View {
        ZStack {
            Color.black.opacity(0.7).ignoresSafeArea()
            VStack(spacing: 14) {
                Text(UIText.paused).font(.system(size: 30, weight: .heavy, design: .serif)).foregroundStyle(.white)
                MenuButton(title: UIText.resume, primary: true) { model.paused = false }
                MenuButton(title: UIText.menu, primary: false) { model.paused = false; onExit() }
            }
        }
    }
}

struct DeadOverlay: View {
    @ObservedObject var model: GameModel
    let onRetry: () -> Void
    let onExit: () -> Void
    var body: some View {
        ZStack {
            Color.black.opacity(0.8).ignoresSafeArea()
            VStack(spacing: 14) {
                Text(UIText.died).font(.system(size: 34, weight: .heavy, design: .serif))
                    .foregroundStyle(Color(red: 0.8, green: 0.25, blue: 0.2))
                MenuButton(title: UIText.retry, primary: true, action: onRetry)
                MenuButton(title: UIText.menu, primary: false, action: onExit)
            }
        }
    }
}
