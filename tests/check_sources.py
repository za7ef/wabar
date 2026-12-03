#!/usr/bin/env python3
"""فحص سريع قبل البناء: وجود ملفات مشروع Godot الأساسية."""
import os, sys
need = ["game/project.godot", "game/export_presets.cfg", "game/version.yml", "game/whatsnew.md"]
miss = [p for p in need if not os.path.exists(p)]
if miss:
    sys.exit("ملفات ناقصة: " + ", ".join(miss))
print("الفحص سليم")
