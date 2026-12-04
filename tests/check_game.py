#!/usr/bin/env python3
"""فحص سريع قبل البناء: ملفات المشروع الأساسية، وتطابق رقم الإصدار، وسلامة النصوص."""
import os, re, sys
err = []
need = ["game/project.godot", "game/export_presets.cfg", "game/version.yml", "game/whatsnew.md",
        "game/main.tscn", "game/ui/menu.gd", "game/ui/texts.gd", "game/ui/hud.gd",
        "game/scenes/walk3d.tscn", "game/scenes/walk3d.gd", "game/scenes/chapter1.tscn", "game/scenes/chapter1.gd",
        "game/npc/philby.glb", "game/npc/old_guide.glb", "game/npc/young_guide.glb", "game/npc/camel.glb", "game/npc/town_elder.glb", "game/npc/town_man.glb", "game/audio/fire_crackle.wav", "game/audio/wolf_howl_0.wav", "game/audio/wolf_howl_1.wav", "game/anim/step_anim.gd", "game/fonts/NotoNaskhArabic.ttf", "game/fonts/OFL.txt", "game/tests/device_check.gd",
        "game/audio/wind_bed.wav", "game/art/mid.png"]
err += ["ملف ناقص: " + p for p in need if not os.path.exists(p)]
proj = open("game/project.godot", encoding="utf-8").read() if os.path.exists("game/project.godot") else ""
ver = re.search(r'MARKETING_VERSION:\s*"?([0-9.]+)', open("game/version.yml", encoding="utf-8").read())
pv = re.search(r'config/version="([0-9.]+)"', proj)
if not ver or not pv or ver.group(1) != pv.group(1):
    err.append("رقم الإصدار في version.yml لا يطابق project.godot")
if 'run/main_scene="res://main.tscn"' not in proj:
    err.append("المشهد الرئيسي ليس القائمة")
# محارف اتجاه النص المخفية تكسر تحليل GDScript
for d, _, fs in os.walk("game"):
    for f in fs:
        if f.endswith(".gd"):
            t = open(os.path.join(d, f), encoding="utf-8").read()
            if re.search("[\u200e\u200f\u202a-\u202e\u2066-\u2069]", t):
                err.append("محرف اتجاه مخفي في " + os.path.join(d, f))
# لا معلومات شخصية غير رابط GitHub
for d, _, fs in os.walk("game/ui"):
    for f in fs:
        t = open(os.path.join(d, f), encoding="utf-8").read()
        if re.search(r"@[a-z0-9.-]+\.(com|net|org)", t):
            err.append("بريد إلكتروني في " + f)
# كل صوت يُطلب بالاسم موجود
import glob
code = open("game/scenes/walk3d.gd", encoding="utf-8").read() + open("game/scenes/chapter1.gd", encoding="utf-8").read()
for name in re.findall(r'"((?:sand_step|cloth|lantern_clink|gust)_)\d', code):
    pass
for name in re.findall(r'"([a-z_]+_\d)"', code) + [p + "0" for p in re.findall(r'"([a-z_]+_)%d"', code)]:
    if not os.path.exists("game/audio/%s.wav" % name):
        err.append("صوت مفقود: " + name)
# لعبة نجاة: ما فيه أي سلاح باللعب
for bad in ["rifle", "khanjar", "ammo", "reload()", "fire()", "toggle_aim"]:
    for f in ["game/scenes/walk3d.gd", "game/scenes/chapter1.gd", "game/ui/hud.gd"]:
        if bad in open(f, encoding="utf-8").read():
            err.append("بقايا سلاح (%s) في %s" % (bad, f))
# الفصل الأول: زر ابدأ يفتح الفصل، وجملة الدليل الشايب مطابقة للقصة المعتمدة
if 'res://scenes/chapter1.tscn' not in open("game/ui/menu.gd", encoding="utf-8").read():
    err.append("زر ابدأ لا يفتح الفصل الأول")
if "يا طويل العمر، الرمل ما يرحم، اللي يتعدّى الماي ما يرجع له." not in open("game/scenes/chapter1.gd", encoding="utf-8").read():
    err.append("جملة الدليل الشايب لا تطابق القصة المعتمدة")
if err:
    sys.exit("\n".join(err))
print("الفحص سليم")


# قاعدة الحركة: كل شخصية/حيوان يتحرك بـ ١٢ لقطة (StepAnim)
import re as _re, pathlib as _pl
_bad = []
for _f in _pl.Path(__file__).resolve().parent.parent.joinpath("game").rglob("*.gd"):
    if "/tests/" in str(_f): continue
    _src = _f.read_text(encoding="utf-8")
    if _re.search(r'res://(npc|hero3d|creatures?|animals?)/[^"]+\.glb', _src) and "instantiate()" in _src:
        if "StepAnim" not in _src and "STEP_FPS" not in _src:
            _bad.append(_f.name)
    if "STEP_FPS :=" in _src and "StepAnim.FPS" not in _src:
        _bad.append(_f.name + " (STEP_FPS لازم = StepAnim.FPS)")
_sa = _pl.Path(__file__).resolve().parent.parent.joinpath("game/anim/step_anim.gd").read_text(encoding="utf-8")
if "const FPS := 12.0" not in _sa: _bad.append("step_anim.gd FPS != 12")
if _bad:
    print("فشل: شخصيات تتحرك بدون StepAnim (١٢ لقطة):", _bad); sys.exit(1)
print("الحركة بلقطات ١٢: سليم")
