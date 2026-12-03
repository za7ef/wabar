#!/usr/bin/env python3
"""فحص قبل البناء: كل صورة وصوت يُستدعى بالاسم في الكود موجود في الموارد، ولا يوجد في نصوص الواجهة ضمير المتكلم."""
import re, pathlib, sys
root = pathlib.Path(__file__).resolve().parent.parent / "ios" / "Wabar"
code = "\n".join(p.read_text(encoding="utf-8") for p in root.rglob("*.swift"))
res = {p.name for p in (root / "Resources").rglob("*") if p.is_file()}
errors = []
for m in re.finditer(r'Tex\.get\("([^"\\]+)"(?:,\s*"(\w+)")?\)', code):
    name = f'{m.group(1)}.{m.group(2) or "png"}'
    if name not in res: errors.append("صورة مفقودة: " + name)
for m in re.finditer(r'(?:sfx|fade)\("([a-z_]+)"', code):
    if m.group(1) + ".wav" not in res: errors.append("صوت مفقود: " + m.group(1))
for m in re.finditer(r'"(music_\w+|amb_\w+|lantern_loop)"', code):
    if m.group(1) + ".wav" not in res: errors.append("صوت مفقود: " + m.group(1))
# أصوات الخطوات تُبنى من اسم السطح ورقم عشوائي 0..2
for surface in ("step_sand", "step_stone"):
    for i in range(3):
        if f"{surface}_{i}.wav" not in res: errors.append(f"صوت مفقود: {surface}_{i}")
for i in range(3):
    if f"ghoul_{i}.png" not in res: errors.append(f"صورة مفقودة: ghoul_{i}")
# ضمير المتكلم ممنوع في نصوص الواجهة (حول اللعبة، السياسات، التحديث)
for f in ("About/AboutView.swift", "About/PolicyView.swift", "About/UpdateChecker.swift"):
    txt = (root / f).read_text(encoding="utf-8")
    for s in re.findall(r'"([^"]*[\u0600-\u06FF][^"]*)"', txt):
        if re.search(r'(^|\s)(نحن|أنا|إحنا)(\s|$)', s): errors.append(f"ضمير المتكلم في {f}: {s}")
if "Mohammed" in code or "هارون" in code: errors.append("اسم شخصي في الكود")
if errors:
    print("\n".join(errors)); sys.exit(1)
print("الموارد والنصوص سليمة:", len(res), "ملف")
