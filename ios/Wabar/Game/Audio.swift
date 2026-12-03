// الصوت التكيّفي: موسيقى حسب الحالة (استكشاف، خطر، مطاردة)، وجو حسب المكان والطقس، ومؤثرات.
import AVFoundation

enum MusicState: String { case explore = "music_explore", danger = "music_danger", chase = "music_chase", none = "" }

@MainActor
final class Audio {
    static let shared = Audio()

    private var loops: [String: AVAudioPlayer] = [:]
    private var sfxPlayers: [AVAudioPlayer] = []
    private var cache: [String: Data] = [:]
    private(set) var music: MusicState = .none
    private var ambience: Set<String> = []
    private var stopGen = 0

    private init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    private func data(_ name: String) -> Data? {
        if let d = cache[name] { return d }
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav"),
              let d = try? Data(contentsOf: url) else { return nil }
        cache[name] = d
        return d
    }

    /// تحميل مسبق لكل الأصوات حتى لا يتقطع الإطار أول مرة يُشغَّل فيها صوت.
    func preload(_ names: [String]) {
        for n in names {
            _ = data(n)
            if let d = cache[n], let p = try? AVAudioPlayer(data: d) { p.prepareToPlay() }
        }
    }

    private func loop(_ name: String) -> AVAudioPlayer? {
        if let p = loops[name] { return p }
        guard let d = data(name), let p = try? AVAudioPlayer(data: d) else { return nil }
        p.numberOfLoops = -1
        p.volume = 0
        p.prepareToPlay()
        loops[name] = p
        return p
    }

    private func fade(_ name: String, to v: Float, over t: TimeInterval) {
        guard let p = loop(name) else { return }
        if v > 0 && !p.isPlaying { p.volume = 0; p.play() }
        p.setVolume(v, fadeDuration: t)
    }

    func setMusic(_ s: MusicState) {
        guard s != music else { return }
        let old = music
        music = s
        let fadeTime: TimeInterval = s == .chase ? 0.6 : 2.0
        if old != .none { fade(old.rawValue, to: 0, over: fadeTime) }
        if s != .none {
            let vol: Float = s == .explore ? 0.45 : 0.7
            fade(s.rawValue, to: vol, over: fadeTime)
        }
    }

    /// الأصوات المحيطة المطلوبة الآن مع مستوى كل واحد.
    func setAmbience(_ wanted: [String: Float]) {
        for name in ambience.union(wanted.keys) {
            fade(name, to: wanted[name] ?? 0, over: 2.5)
        }
        ambience = Set(wanted.keys)
    }

    private var hissOn: Bool?
    func setLanternHiss(_ on: Bool) {
        guard hissOn != on else { return }
        hissOn = on
        fade("lantern_loop", to: on ? 0.12 : 0, over: 0.4)
    }

    func sfx(_ name: String, volume: Float = 1, pan: Float = 0, rate: Float = 1) {
        sfxPlayers.removeAll { !$0.isPlaying }
        guard sfxPlayers.count < 12, let d = data(name), let p = try? AVAudioPlayer(data: d) else { return }
        p.volume = volume
        p.pan = max(-1, min(1, pan))
        if rate != 1 { p.enableRate = true; p.rate = rate }
        p.play()
        sfxPlayers.append(p)
    }

    func stopAll() {
        for p in loops.values { p.setVolume(0, fadeDuration: 0.5) }
        stopGen += 1
        let g = stopGen
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 600_000_000)
            guard let self, self.stopGen == g, self.music == .none, self.ambience.isEmpty else { return }
            for p in self.loops.values { p.stop() }
        }
        music = .none
        ambience = []
        hissOn = nil
    }

    func pauseAll(_ paused: Bool) {
        for p in loops.values {
            if paused { p.pause() } else if p.volume > 0 { p.play() }
        }
    }
}
