// المشهد الرئيسي: الحركة والكاميرا والإضاءة والطقس والعدو والصوت التكيّفي.
import SpriteKit
import UIKit

private let designHeight: CGFloat = 720
private let bgScale: CGFloat = designHeight / 672     // ارتفاع صور الخلفية 672
private let heroScale: CGFloat = 0.86

enum Tex {
    private static var cache: [String: SKTexture] = [:]
    static func get(_ name: String, _ ext: String = "png") -> SKTexture {
        let key = name + "." + ext
        if let t = cache[key] { return t }
        let img = Bundle.main.path(forResource: name, ofType: ext).flatMap { UIImage(contentsOfFile: $0) } ?? UIImage()
        let t = SKTexture(image: img)
        t.filteringMode = .linear
        cache[key] = t
        return t
    }
}

private struct Interactable {
    enum Kind { case item(String), well, exit, end }
    let id: String
    let kind: Kind
    let x: CGFloat
    let node: SKNode?
}

final class GameScene: SKScene {
    weak var model: GameModel?
    private(set) var st = SaveData()

    // العقد
    private let world = SKNode()
    private let cam = SKCameraNode()
    private let skyLayer = SKNode()
    private let groundLayer = SKNode()
    private let hero = SKNode()
    private let heroBody = SKSpriteNode(texture: Tex.get("hero_body"))
    private let footBack = SKSpriteNode(texture: Tex.get("hero_foot_back"))
    private let footFront = SKSpriteNode(texture: Tex.get("hero_foot_front"))
    private let heroPose = SKSpriteNode(texture: Tex.get("hero_pose_2"))
    private let lantern = SKLightNode()
    private let fadeNode = SKSpriteNode(color: .black, size: .zero)
    private let vignette = SKSpriteNode()
    private let grain = SKSpriteNode()
    private var grainTextures: [SKTexture] = []
    private let stormTint = SKSpriteNode(color: UIColor(red: 0.55, green: 0.38, blue: 0.2, alpha: 1), size: .zero)
    private var sand: SKEmitterNode?

    // العدو
    private var ghoul: SKSpriteNode?
    private var ghoulHP = 3
    private enum GState { case patrol, stalk, chase, attack, stagger, dead }
    private var gState: GState = .patrol
    private var gTimer: TimeInterval = 0
    private var gDir: CGFloat = -1
    private var gFrameT: TimeInterval = 0
    private var gFrame = 0
    private var gGrowlT: TimeInterval = 3
    private var gAttackCD: TimeInterval = 0
    private let ghoulRange: ClosedRange<CGFloat> = 1900...3100

    // حالة اللاعب
    private var areaWidth: CGFloat = 4000
    private var groundY: CGFloat = 165
    private var vx: CGFloat = 0
    private var facing: CGFloat = 1
    private var phase: CGFloat = 0
    private var lastStepHalf = 0
    private var idleT: TimeInterval = 0
    private var actionLock: TimeInterval = 0
    private var fireCD: TimeInterval = 0
    private var lanternOn = true
    private var interactables: [Interactable] = []
    private var nearest: Interactable?

    // الوقت والطقس
    private var lastTime: TimeInterval = 0
    private var hudT: TimeInterval = 0
    private var musicT: TimeInterval = 0
    private var grainT: TimeInterval = 0
    private var grainI = 0
    private var storm = false
    private var stormT: TimeInterval = 45
    private var thirstWarned = false
    private var thirstDmgT: TimeInterval = 0
    private var transitioning = false
    private var built = false

    // MARK: الإعداد
    override func didMove(to view: SKView) {
        backgroundColor = .black
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        scaleMode = .aspectFill
        view.ignoresSiblingOrder = true
        // ارتفاع ثابت للعالم (720)، والعرض حسب نسبة الشاشة حتى لا يُقص شي
        if view.bounds.height > 0 {
            size = CGSize(width: designHeight * view.bounds.width / view.bounds.height, height: designHeight)
        }
        guard !built, let model else { return }
        built = true
        st = model.data
        lanternOn = model.lanternOn && st.oil > 0

        addChild(world)
        addChild(cam)
        camera = cam
        world.addChild(skyLayer)
        world.addChild(groundLayer)
        setupHero()
        setupOverlays()

        Audio.shared.preload(["step_sand_0", "step_sand_1", "step_sand_2", "step_stone_0", "step_stone_1", "step_stone_2",
                              "rifle_fire", "rifle_reload", "rifle_empty", "ghoul_growl", "ghoul_scream", "ghoul_hit",
                              "hurt", "pickup", "drink", "lantern_toggle", "stinger", "khanjar"])
        build(area: st.area, x: CGFloat(st.x))
        cam.position = CGPoint(x: clampCam(hero.position.x), y: designHeight / 2)
        if !st.seenIntro {
            st.seenIntro = true
            model.say(Story.intro)
        }
        model.showArea(st.area)
        pushHUD()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        layoutOverlays()
    }

    private func setupHero() {
        // الجسم فوق القدمين، والقدمان تتحركان بحركة إجرائية سلسة
        for s in [heroBody, footBack, footFront, heroPose] {
            s.lightingBitMask = 1
            s.shadowedBitMask = 0
        }
        heroBody.anchorPoint = CGPoint(x: 0.5, y: 0)
        heroBody.position = .zero
        heroBody.zPosition = 2
        // مواقع القدمين مقتطعة من صورة الوقوف: الخلفية x 0–75، الأمامية x 75–182، الصف 228–256
        footBack.anchorPoint = CGPoint(x: 0.5, y: 0)
        footFront.anchorPoint = CGPoint(x: 0.5, y: 0)
        footBack.zPosition = 1
        footFront.zPosition = 1
        heroPose.anchorPoint = CGPoint(x: 0.5, y: 0)
        heroPose.isHidden = true
        heroPose.zPosition = 3
        hero.addChild(footBack)
        hero.addChild(footFront)
        hero.addChild(heroBody)
        hero.addChild(heroPose)
        hero.setScale(heroScale)
        hero.zPosition = 10

        lantern.categoryBitMask = 1
        lantern.falloff = 1.6
        lantern.lightColor = UIColor(red: 1.0, green: 0.78, blue: 0.45, alpha: 1)
        lantern.position = CGPoint(x: 58, y: 150)   // مكان الفانوس في يد البطل
        lantern.zPosition = 5
        hero.addChild(lantern)
        groundLayer.addChild(hero)
    }

    private func setupOverlays() {
        fadeNode.zPosition = 1000
        fadeNode.alpha = 0
        cam.addChild(fadeNode)

        vignette.texture = Self.vignetteTexture()
        vignette.zPosition = 900
        cam.addChild(vignette)

        grainTextures = (0..<4).map { Self.grainTexture(seed: $0) }
        grain.texture = grainTextures[0]
        grain.zPosition = 910
        grain.alpha = 0.07
        grain.blendMode = .add
        cam.addChild(grain)

        stormTint.zPosition = 880
        stormTint.alpha = 0
        cam.addChild(stormTint)

        let e = SKEmitterNode()
        e.particleTexture = Self.dotTexture()
        e.particleBirthRate = 0
        e.particleLifetime = 1.6
        e.particleSpeed = 900
        e.particleSpeedRange = 300
        e.emissionAngle = .pi
        e.emissionAngleRange = 0.15
        e.particleAlpha = 0.55
        e.particleAlphaRange = 0.3
        e.particleScale = 0.6
        e.particleScaleRange = 0.5
        e.particleColor = UIColor(red: 0.85, green: 0.68, blue: 0.45, alpha: 1)
        e.particleColorBlendFactor = 1
        e.zPosition = 870
        cam.addChild(e)
        sand = e
        layoutOverlays()
    }

    private func layoutOverlays() {
        let s = size
        fadeNode.size = CGSize(width: s.width + 40, height: s.height + 40)
        vignette.size = s
        grain.size = s
        stormTint.size = s
        sand?.position = CGPoint(x: s.width / 2 + 40, y: 0)
        sand?.particlePositionRange = CGVector(dx: 0, dy: s.height)
    }

    // MARK: بناء المنطقة
    private func build(area: Area, x: CGFloat) {
        skyLayer.removeAllChildren()
        groundLayer.children.filter { $0 !== hero }.forEach { $0.removeFromParent() }
        interactables.removeAll()
        ghoul = nil
        st.area = area

        let bgName: String
        switch area {
        case .ruins:
            areaWidth = 4200; groundY = 165; bgName = "bg_ruins"
            lantern.ambientColor = UIColor(white: 0.42, alpha: 1)
        case .tunnel:
            areaWidth = 3600; groundY = 115; bgName = "bg_tunnel"
            lantern.ambientColor = UIColor(white: 0.06, alpha: 1)
        }

        let tex = Tex.get(bgName, "jpg")
        let w = tex.size().width * bgScale
        for i in 0..<Int(ceil(areaWidth / w) + 1) {
            let s = SKSpriteNode(texture: tex)
            s.anchorPoint = CGPoint(x: 0.5, y: 0)
            s.yScale = bgScale
            s.xScale = i % 2 == 0 ? bgScale : -bgScale   // عكس كل لوح لتقليل التكرار وتطابق الحواف
            s.position = CGPoint(x: CGFloat(i) * w + w / 2 - 1, y: 0)
            s.lightingBitMask = 1
            s.zPosition = -10
            groundLayer.addChild(s)
        }

        switch area {
        case .ruins:
            addItem("water1", x: 950, tex: "item_0")
            addItem("ammo1", x: 1750, tex: "item_2")
            addMarker(id: "well", kind: .well, x: 3850, label: nil)
        case .tunnel:
            addMarker(id: "exit", kind: .exit, x: 180, label: nil)
            addItem("oil1", x: 1150, tex: "item_1")
            addItem("ammo2", x: 1600, tex: "item_2")
            addItem("water2", x: 2350, tex: "item_0")
            addMarker(id: "end", kind: .end, x: 3450, label: nil)
            if !st.ghoulDead { spawnGhoul(x: 2900) }
        }

        hero.position = CGPoint(x: x, y: groundY)
        vx = 0
        updateLantern(dt: 0)
        applyAmbience()
        stormT = 40
        setStorm(false, announce: false)
    }

    private func addItem(_ id: String, x: CGFloat, tex: String) {
        guard !st.picked.contains(id) else { return }
        let s = SKSpriteNode(texture: Tex.get(tex))
        s.anchorPoint = CGPoint(x: 0.5, y: 0)
        s.setScale(0.6)
        s.position = CGPoint(x: x, y: groundY + 4)
        s.lightingBitMask = 1
        s.zPosition = 5
        let up = SKAction.moveBy(x: 0, y: 6, duration: 1.1)
        up.timingMode = .easeInEaseOut
        s.run(.repeatForever(.sequence([up, up.reversed()])))
        groundLayer.addChild(s)
        interactables.append(Interactable(id: id, kind: .item(id), x: x, node: s))
    }

    private func addMarker(id: String, kind: Interactable.Kind, x: CGFloat, label: String?) {
        interactables.append(Interactable(id: id, kind: kind, x: x, node: nil))
    }

    private func spawnGhoul(x: CGFloat) {
        let g = SKSpriteNode(texture: Tex.get("ghoul_0"))
        g.anchorPoint = CGPoint(x: 0.5, y: 0)
        g.setScale(0.92)
        g.position = CGPoint(x: x, y: groundY)
        g.lightingBitMask = 1
        g.zPosition = 9
        g.alpha = 0.95
        groundLayer.addChild(g)
        ghoul = g
        ghoulHP = 3
        gState = .patrol
        gDir = -1
    }

    // MARK: الحلقة الرئيسية
    override func update(_ currentTime: TimeInterval) {
        let raw = lastTime == 0 ? 1.0 / 60 : currentTime - lastTime
        lastTime = currentTime
        guard let model, !model.paused, !model.dead else { return }
        let dt = CGFloat(min(raw, 1.0 / 30))

        updateHero(dt: dt, model: model)
        updateGhoul(dt: dt)
        updateSurvival(dt: dt)
        updateLantern(dt: dt)
        updateWeather(dt: dt)
        updateCamera(dt: dt)
        updateGrain(dt: dt)

        musicT -= Double(dt)
        if musicT <= 0 { musicT = 0.4; updateMusic() }
        hudT -= Double(dt)
        if hudT <= 0 { hudT = 0.2; pushHUD() }
    }

    private func updateHero(dt: CGFloat, model: GameModel) {
        actionLock = max(0, actionLock - Double(dt))
        fireCD = max(0, fireCD - Double(dt))
        let input: CGFloat = (transitioning || actionLock > 0) ? 0 : model.moveDir
        let maxSpeed: CGFloat = storm ? 120 : 175
        // تسارع وتباطؤ ناعمان بدل التوقف المفاجئ
        let k = 1 - exp(-dt * (input == 0 ? 10 : 7))
        vx += (input * maxSpeed - vx) * k
        if abs(vx) < 2 && input == 0 { vx = 0 }
        if input != 0 { facing = input > 0 ? 1 : -1 }
        hero.xScale = facing * heroScale

        var x = hero.position.x + vx * dt
        x = max(60, min(areaWidth - 60, x))
        hero.position.x = x

        // المشية الإجرائية: طول الخطوة ثابت فالقدم لا تنزلق على الأرض
        let speed = abs(vx)
        let stride: CGFloat = 46
        phase += speed * dt / stride * .pi
        let moving = speed > 8
        let amt = min(1, speed / 120)
        let s = sin(phase), c = cos(phase)
        footFront.position = CGPoint(x: 37.5 + s * 20 * amt, y: max(0, c) * 9 * amt)
        footBack.position = CGPoint(x: -53.5 - s * 20 * amt, y: max(0, -c) * 9 * amt)
        footFront.zRotation = max(0, c) * 0.18 * amt
        footBack.zRotation = max(0, -c) * 0.18 * amt
        idleT += Double(dt)
        let breathe = CGFloat(sin(idleT * 2.1)) * 0.006 * (1 - amt)
        heroBody.position = CGPoint(x: 0, y: abs(c) * 4 * amt)
        heroBody.zRotation = -s * 0.012 * amt - 0.02 * amt   // ميلان خفيف للأمام وقت المشي
        heroBody.yScale = 1 + breathe
        lantern.position = CGPoint(x: 58 + s * 3 * amt, y: 150 + abs(c) * 4 * amt)

        // صوت الخطوة عند كل ملامسة للأرض
        if moving {
            let half = Int(floor(phase / .pi))
            if half != lastStepHalf {
                lastStepHalf = half
                let surface = st.area == .ruins ? "step_sand" : "step_stone"
                Audio.shared.sfx("\(surface)_\(Int.random(in: 0...2))", volume: st.area == .ruins ? 0.5 : 0.7,
                                 rate: Float.random(in: 0.92...1.08))
            }
        }

        // أقرب شي يمكن التفاعل معه
        nearest = interactables.min { abs($0.x - x) < abs($1.x - x) }
        if let n = nearest, abs(n.x - x) > 90 { nearest = nil }
        let p = promptText(nearest)
        if model.prompt != p { model.prompt = p }
    }

    private func promptText(_ i: Interactable?) -> String? {
        guard let i else { return nil }
        switch i.kind {
        case .item: return UIText.promptPick
        case .well: return UIText.promptWell
        case .exit: return UIText.promptExit
        case .end: return UIText.promptEnd
        }
    }

    private func updateCamera(dt: CGFloat) {
        // متابعة ناعمة مع نظرة للأمام في اتجاه الحركة
        let lead = facing * min(160, 60 + abs(vx) * 0.6)
        let target = clampCam(hero.position.x + lead)
        let k = 1 - exp(-dt * 4.5)
        cam.position.x += (target - cam.position.x) * k
        cam.position.y = designHeight / 2
                if storm {
            cam.position.y += CGFloat.random(in: -1.2...1.2)
        }
    }

    private func clampCam(_ x: CGFloat) -> CGFloat {
        let half = size.width / 2
        return max(half, min(areaWidth - half, x))
    }

    private func updateGrain(dt: CGFloat) {
        grainT += Double(dt)
        if grainT > 1.0 / 24 {
            grainT = 0
            grainI = (grainI + 1) % grainTextures.count
            grain.texture = grainTextures[grainI]
            grain.xScale = Bool.random() ? 1 : -1
        }
    }

    // MARK: البقاء
    private func updateSurvival(dt: CGFloat) {
        let drain: Double = st.area == .ruins ? (storm ? 0.9 : 0.45) : 0.25
        st.water = max(0, st.water - drain * Double(dt))
        if st.water < 25 && !thirstWarned { thirstWarned = true; model?.say(Story.thirsty) }
        if st.water > 40 { thirstWarned = false }
        if st.water <= 0 {
            thirstDmgT += Double(dt)
            if thirstDmgT > 12 { thirstDmgT = 0; damage(1) }
        }
        if lanternOn {
            st.oil = max(0, st.oil - 0.55 * Double(dt))
            if st.oil <= 0 {
                lanternOn = false
                Audio.shared.sfx("lantern_toggle")
                model?.say(Story.lanternEmpty)
            }
        }
    }

    private func updateLantern(dt: CGFloat) {
        let flicker = CGFloat.random(in: 0.92...1.0)
        let lowOil = st.oil < 15 ? CGFloat(0.6 + 0.4 * (st.oil / 15)) : 1
        lantern.isEnabled = true
        if lanternOn {
            lantern.lightColor = UIColor(red: 1.0 * flicker * lowOil, green: 0.78 * flicker * lowOil, blue: 0.45 * flicker * lowOil, alpha: 1)
        } else {
            lantern.lightColor = .black
        }
        Audio.shared.setLanternHiss(lanternOn)
    }

    private func damage(_ n: Int) {
        st.hp = max(0, st.hp - n)
        Audio.shared.sfx("hurt")
        model?.hurtFlash = 1
        heroBody.run(.sequence([.colorize(with: .red, colorBlendFactor: 0.6, duration: 0.05),
                                .colorize(withColorBlendFactor: 0, duration: 0.3)]))
        if st.hp <= 0 {
            model?.dead = true
            Audio.shared.setMusic(.none)
            Audio.shared.sfx("stinger")
        }
        pushHUD()
    }

    // MARK: الطقس
    private func updateWeather(dt: CGFloat) {
        guard st.area == .ruins else { return }
        stormT -= Double(dt)
        if stormT <= 0 {
            if storm { setStorm(false, announce: true); stormT = Double.random(in: 70...110) }
            else { setStorm(true, announce: true); stormT = Double.random(in: 22...32) }
        }
    }

    private func setStorm(_ on: Bool, announce: Bool) {
        let active = on && st.area == .ruins
        storm = active
        sand?.particleBirthRate = active ? 420 : 0
        stormTint.removeAllActions()
        stormTint.run(.fadeAlpha(to: active ? 0.28 : 0, duration: 2.5))
        if announce && active { model?.say(Story.stormStart) }
        applyAmbience()
    }

    private func applyAmbience() {
        switch st.area {
        case .ruins: Audio.shared.setAmbience(storm ? ["amb_storm": 0.9, "amb_desert": 0.2] : ["amb_desert": 0.7])
        case .tunnel: Audio.shared.setAmbience(["amb_tunnel": 0.8])
        }
    }

    private func updateMusic() {
        var s: MusicState = .explore
        if let g = ghoul, gState != .dead {
            let d = abs(g.position.x - hero.position.x)
            if gState == .chase || gState == .attack { s = .chase }
            else if d < 950 { s = .danger }
        }
        Audio.shared.setMusic(s)
    }

    // MARK: السعلوة
    private func updateGhoul(dt: CGFloat) {
        guard let g = ghoul else { return }
        gAttackCD = max(0, gAttackCD - Double(dt))
        gTimer -= Double(dt)
        let dx = hero.position.x - g.position.x
        let d = abs(dx)
        // السعلوة تخاف من النور: تقرب ببطء لو الفانوس شغّال، وتطارد بسرعة في الظلام
        let lit = lanternOn && d < 330

        switch gState {
        case .dead:
            return
        case .patrol:
            g.position.x += gDir * 45 * dt
            if g.position.x < ghoulRange.lowerBound { gDir = 1 }
            if g.position.x > ghoulRange.upperBound { gDir = -1 }
            if d < 820 { gState = .stalk; seeGhoul() }
        case .stalk:
            gDir = dx > 0 ? 1 : -1
            g.position.x += gDir * (lit ? 40 : 95) * dt
            if !lit && d < 520 { gState = .chase; Audio.shared.sfx("ghoul_scream", volume: 0.8, pan: Float(-dx / 600)) }
            if d < 85 { gState = .attack }
            if d > 1300 { gState = .patrol }
        case .chase:
            gDir = dx > 0 ? 1 : -1
            g.position.x += gDir * (lit ? 120 : 210) * dt
            if d < 85 { gState = .attack }
            if d > 1100 { gState = .stalk }
        case .attack:
            gDir = dx > 0 ? 1 : -1
            if gAttackCD <= 0 && d < 100 {
                gAttackCD = 1.3
                Audio.shared.sfx("ghoul_scream", volume: 0.9)
                g.run(.sequence([.moveBy(x: gDir * 26, y: 0, duration: 0.1), .moveBy(x: -gDir * 26, y: 0, duration: 0.25)]))
                damage(1)
                hero.position.x += gDir * 50
            }
            if d > 120 { gState = .chase }
        case .stagger:
            g.position.x -= gDir * 70 * dt
            if gTimer <= 0 { gState = .stalk }
        }
        g.position.x = max(ghoulRange.lowerBound - 600, min(areaWidth - 80, g.position.x))

        // الصورة تواجه اتجاه حركتها (الأصل يواجه اليمين)
        g.xScale = gDir * 0.92
        let speedFactor: Double = gState == .chase ? 9 : (gState == .attack ? 0 : 4.5)
        gFrameT += Double(dt) * speedFactor
        let tex: String
        if gState == .attack && gAttackCD > 0.9 { tex = "ghoul_3" }
        else { gFrame = Int(gFrameT) % 3; tex = "ghoul_\(gFrame)" }
        g.texture = Tex.get(tex)
        g.position.y = groundY + abs(CGFloat(sin(gFrameT * .pi))) * 3

        gGrowlT -= Double(dt)
        if gGrowlT <= 0 && d < 1100 {
            gGrowlT = Double.random(in: 4...8)
            let vol = Float(max(0.1, 1 - d / 1100))
            Audio.shared.sfx("ghoul_growl", volume: vol, pan: Float(-dx / 700), rate: Float.random(in: 0.85...1.1))
        }
    }

    private func seeGhoul() {
        guard !st.seenGhoul else { return }
        st.seenGhoul = true
        Audio.shared.sfx("stinger", volume: 0.9)
        model?.say(Story.ghoulSeen)
    }

    // MARK: أوامر اللاعب
    func playerFire() {
        guard !transitioning, fireCD <= 0, model?.dead == false else { return }
        if st.mag <= 0 {
            if st.reserve > 0 { playerReload() } else { Audio.shared.sfx("rifle_empty") }
            return
        }
        st.mag -= 1
        fireCD = 0.9
        actionLock = 0.55
        vx = 0
        heroBody.isHidden = true; footBack.isHidden = true; footFront.isHidden = true
        heroPose.isHidden = false
        heroPose.texture = Tex.get("hero_pose_2")
        heroPose.run(.sequence([
            .wait(forDuration: 0.12),
            .run { [weak self] in self?.shotNow() },
            .wait(forDuration: 0.1),
            .setTexture(Tex.get("hero_pose_2")),
            .wait(forDuration: 0.33),
            .run { [weak self] in
                self?.heroPose.isHidden = true
                self?.heroBody.isHidden = false; self?.footBack.isHidden = false; self?.footFront.isHidden = false
            },
        ]))
        pushHUD()
    }

    private func shotNow() {
        heroPose.texture = Tex.get("hero_pose_3")
        Audio.shared.sfx("rifle_fire")
        // وميض الطلقة يضيء المكان لحظة
        let flash = SKLightNode()
        flash.categoryBitMask = 1
        flash.lightColor = UIColor(red: 1, green: 0.85, blue: 0.6, alpha: 1)
        flash.falloff = 1
        flash.position = CGPoint(x: hero.position.x + facing * 170, y: hero.position.y + 175)
        groundLayer.addChild(flash)
        flash.run(.sequence([.wait(forDuration: 0.06), .removeFromParent()]))
        cam.run(.sequence([.moveBy(x: -facing * 6, y: 0, duration: 0.04), .moveBy(x: facing * 6, y: 0, duration: 0.08)]))

        guard let g = ghoul, gState != .dead else { return }
        let dx = g.position.x - hero.position.x
        guard dx * facing > 0, abs(dx) < 900 else { return }
        hitGhoul(dx: dx)
    }

    private func hitGhoul(dx: CGFloat) {
        guard let g = ghoul else { return }
        ghoulHP -= 1
        Audio.shared.sfx("ghoul_hit")
        g.run(.sequence([.colorize(with: .white, colorBlendFactor: 0.7, duration: 0.03), .colorize(withColorBlendFactor: 0, duration: 0.2)]))
        if ghoulHP <= 0 {
            gState = .dead
            st.ghoulDead = true
            Audio.shared.sfx("ghoul_scream", rate: 0.8)
            g.run(.sequence([.group([.fadeOut(withDuration: 1.4), .moveBy(x: 0, y: -30, duration: 1.4)]), .removeFromParent()]))
            ghoul = nil
            model?.say(Story.ghoulDead)
            model?.save()
        } else {
            gState = .stagger
            gTimer = 0.9
            gDir = dx > 0 ? -1 : 1
        }
    }

    /// طعنة بالخنجر: قريبة المدى ولا تحتاج رصاص.
    func playerStab() {
        guard !transitioning, fireCD <= 0, actionLock <= 0, model?.dead == false else { return }
        fireCD = 0.6
        actionLock = 0.35
        vx = 0
        Audio.shared.sfx("khanjar")
        heroBody.run(.sequence([.rotate(toAngle: -0.12, duration: 0.08), .rotate(toAngle: 0, duration: 0.2)]))
        hero.run(.sequence([.moveBy(x: facing * 14, y: 0, duration: 0.08), .moveBy(x: -facing * 14, y: 0, duration: 0.2)]))
        guard let g = ghoul, gState != .dead else { return }
        let dx = g.position.x - hero.position.x
        guard dx * facing > 0, abs(dx) < 130 else { return }
        hitGhoul(dx: dx)
    }

    func playerReload() {
        guard st.mag < GameModel.magSize, st.reserve > 0, actionLock <= 0 else { return }
        let n = min(GameModel.magSize - st.mag, st.reserve)
        st.mag += n
        st.reserve -= n
        actionLock = 0.7
        Audio.shared.sfx("rifle_reload")
        pushHUD()
    }

    func toggleLantern() {
        guard st.oil > 0 else { model?.say(Story.lanternEmpty); return }
        lanternOn.toggle()
        Audio.shared.sfx("lantern_toggle")
        pushHUD()
    }

    func drink() {
        guard st.waterBags > 0 else { model?.say(Story.noWater); return }
        st.waterBags -= 1
        st.water = min(100, st.water + 70)
        Audio.shared.sfx("drink")
        pushHUD()
    }

    func playerInteract() {
        guard let n = nearest, !transitioning else { return }
        switch n.kind {
        case .item(let id):
            guard !st.picked.contains(id) else { return }
            st.picked.append(id)
            Audio.shared.sfx("pickup")
            n.node?.run(.sequence([.group([.fadeOut(withDuration: 0.25), .moveBy(x: 0, y: 30, duration: 0.25)]), .removeFromParent()]))
            interactables.removeAll { $0.id == n.id }
            switch id {
            case "water1", "water2": st.waterBags += 1; model?.say(Story.water)
            case "ammo1", "ammo2": st.reserve += 5; model?.say(Story.bullets)
            case "oil1": st.oil = min(100, st.oil + 60); model?.say(Story.oil)
            default: break
            }
            pushHUD()
            model?.save()
        case .well:
            go(to: .tunnel, x: 320)
        case .exit:
            go(to: .ruins, x: 3700)
        case .end:
            model?.say(Story.endOfSlice)
            model?.save()
        }
    }

    private func go(to area: Area, x: CGFloat) {
        transitioning = true
        vx = 0
        fadeNode.run(.sequence([
            .fadeIn(withDuration: 0.6),
            .run { [weak self] in
                guard let self else { return }
                self.build(area: area, x: x)
                self.cam.position.x = self.clampCam(x)
                self.model?.showArea(area)
                if area == .tunnel && !self.st.seenTunnel { self.st.seenTunnel = true; self.model?.say(Story.enterTunnel) }
                self.model?.save()
            },
            .fadeOut(withDuration: 0.6),
            .run { [weak self] in self?.transitioning = false },
        ]))
    }

    // MARK: الحفظ والواجهة
    func snapshot() -> SaveData {
        var s = st
        s.x = Double(hero.position.x)
        return s
    }

    private func pushHUD() {
        guard let model else { return }
        let s = snapshot()
        if model.data != s { model.data = s }
        if model.lanternOn != lanternOn { model.lanternOn = lanternOn }
    }

    // MARK: قوام مولّدة
    private static func vignetteTexture() -> SKTexture {
        let size = CGSize(width: 512, height: 288)
        let img = UIGraphicsImageRenderer(size: size).image { ctx in
            let colors = [UIColor.clear.cgColor, UIColor(white: 0, alpha: 0.85).cgColor] as CFArray
            let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0.45, 1])!
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            ctx.cgContext.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c, endRadius: size.width * 0.62,
                                             options: [.drawsAfterEndLocation])
        }
        return SKTexture(image: img)
    }

    private static func grainTexture(seed: Int) -> SKTexture {
        let w = 256, h = 144
        var gen = SystemRandomNumberGenerator()
        var px = [UInt8](repeating: 0, count: w * h * 4)
        for i in 0..<(w * h) {
            let v = UInt8.random(in: 0...255, using: &gen)
            px[i * 4] = v; px[i * 4 + 1] = v; px[i * 4 + 2] = v; px[i * 4 + 3] = 255
        }
        let t = SKTexture(data: Data(px), size: CGSize(width: w, height: h))
        t.filteringMode = .nearest
        return t
    }

    private static func dotTexture() -> SKTexture {
        let size = CGSize(width: 8, height: 3)
        let img = UIGraphicsImageRenderer(size: size).image { ctx in
            UIColor.white.setFill()
            ctx.cgContext.fillEllipse(in: CGRect(origin: .zero, size: size))
        }
        return SKTexture(image: img)
    }
}
