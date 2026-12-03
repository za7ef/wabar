// حالة اللعبة المشتركة بين المشهد وواجهة SwiftUI، والحفظ.
import Foundation
import SwiftUI

enum Area: Int, Codable {
    case ruins = 0, tunnel = 1
    var title: String { self == .ruins ? UIText.areaRuins : UIText.areaTunnel }
}

struct SaveData: Codable, Equatable {
    var area: Area = .ruins
    var x: Double = 300
    var hp: Int = 5
    var water: Double = 100
    var oil: Double = 100
    var waterBags: Int = 1
    var mag: Int = 5
    var reserve: Int = 5
    var picked: [String] = []
    var ghoulDead = false
    var seenIntro = false
    var seenTunnel = false
    var seenGhoul = false
}

@MainActor
final class GameModel: ObservableObject {
    static let maxHP = 5
    static let magSize = 5
    static let saveKey = "wabar.save.v1"

    @Published var data = SaveData()
    @Published var lanternOn = true
    @Published var subtitle: Line?
    @Published var prompt: String?
    @Published var areaBanner: String?
    @Published var toast: String?
    @Published var dead = false
    @Published var paused = false
    @Published var hurtFlash = 0.0

    /// اتجاه الحركة من أزرار اللمس: ‎-1 يسار، 0 وقوف، 1 يمين.
    var moveDir: CGFloat = 0
    weak var scene: GameScene?

    private var queue: [Line] = []
    private var lineTask: Task<Void, Never>?

    // MARK: الحفظ
    static var hasSave: Bool { UserDefaults.standard.data(forKey: saveKey) != nil }

    static func loadSave() -> SaveData? {
        guard let d = UserDefaults.standard.data(forKey: saveKey) else { return nil }
        return try? JSONDecoder().decode(SaveData.self, from: d)
    }

    func save(showToast: Bool = false) {
        guard !dead else { return }   // لا يُحفظ وقت الموت حتى يرجع اللاعب من آخر حفظ سليم
        if let st = scene?.snapshot() { data = st }
        if let d = try? JSONEncoder().encode(data) { UserDefaults.standard.set(d, forKey: Self.saveKey) }
        if showToast { flash(UIText.saved) }
    }

    func start(fresh: Bool) {
        data = fresh ? SaveData() : (Self.loadSave() ?? SaveData())
        if fresh { UserDefaults.standard.removeObject(forKey: Self.saveKey) }
        lanternOn = data.oil > 0
        dead = false
        paused = false
        clearLines()
        prompt = nil
    }

    // MARK: الترجمة السفلية
    func say(_ lines: [Line]) {
        queue.append(contentsOf: lines)
        if lineTask == nil { playNext() }
    }

    private func playNext() {
        guard !queue.isEmpty else { subtitle = nil; lineTask = nil; return }
        let l = queue.removeFirst()
        subtitle = l
        lineTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(l.duration * 1_000_000_000))
            guard !Task.isCancelled else { return }
            self?.playNext()
        }
    }

    /// تخطي السطر الحالي عند لمس الترجمة.
    func skipLine() {
        lineTask?.cancel()
        lineTask = nil
        playNext()
    }

    func clearLines() {
        lineTask?.cancel(); lineTask = nil; queue.removeAll(); subtitle = nil
    }

    func flash(_ text: String) {
        toast = text
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            if self?.toast == text { self?.toast = nil }
        }
    }

    func showArea(_ a: Area) {
        areaBanner = a.title
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            if self?.areaBanner == a.title { self?.areaBanner = nil }
        }
    }

    // MARK: أوامر اللاعب
    func fire() { scene?.playerFire() }
    func interact() { scene?.playerInteract() }
    func reload() { scene?.playerReload() }
    func stab() { scene?.playerStab() }

    func toggleLantern() { scene?.toggleLantern() }
    func drink() { scene?.drink() }
}
