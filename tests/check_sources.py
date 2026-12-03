#!/usr/bin/env python3
"""فحص قبل البناء لكلا المشروعين: نسخة SwiftUI (ios/) ونسخة Godot (game/)."""
import os, subprocess, sys
here = os.path.dirname(os.path.abspath(__file__))
rc = 0
for name, folder in (("check_ios.py", "ios"), ("check_game.py", "game")):
    if os.path.isdir(folder):
        rc |= subprocess.call([sys.executable, os.path.join(here, name)])
sys.exit(rc)
