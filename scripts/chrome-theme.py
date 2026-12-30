#!/usr/bin/env python3
"""يجعل كروم يأخذ ألوانه من ثيم GTK في كل ملفات التعريف. أغلق كروم أولاً."""
import glob, json, os, shutil, subprocess, sys, time

if subprocess.run(["pgrep", "-x", "chrome"], stdout=subprocess.DEVNULL).returncode == 0:
    sys.exit("كروم يعمل — أغلقه أولاً، وإلا كتب إعداداته فوق التعديل.")
for p in glob.glob(os.path.expanduser("~/.config/google-chrome/*/Preferences")):
    name = os.path.basename(os.path.dirname(p))
    if name not in ("Default",) and not name.startswith("Profile "):
        continue
    with open(p, encoding="utf-8") as f:
        d = json.load(f)
    t = d.setdefault("extensions", {}).setdefault("theme", {})
    if t.get("system_theme") == 1 and not t.get("id"):
        print(name, "— مضبوط مسبقاً"); continue
    shutil.copy2(p, p + ".bak-" + time.strftime("%Y%m%d-%H%M%S"))
    t["id"], t["system_theme"] = "", 1
    tmp = p + ".tmp-gm"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(d, f, ensure_ascii=False, separators=(",", ":"))
    shutil.copymode(p, tmp); os.replace(tmp, p)
    print(name, "— ضُبط")
