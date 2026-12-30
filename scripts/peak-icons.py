#!/usr/bin/env python3
"""Graphite-Peak — ثيم أيقونات الإصدار 3.

يقرأ الأصل من Papirus/hicolor في كل مرة ويبني الثيم في مجلد جديد ثم يبدّله،
فتكرار التشغيل آمن.
 - التطبيقات: تدرّج جرافيت بارد بتباين أعلى من الإصدار السابق
 - المجلدات: جرافيت؛ العنبر للمجلد المفتوح وحده
 - شريط النظام: لون واحد، والعنبر لحالات التنبيه وحدها
"""
import configparser, glob, os, pathlib, re, shutil, subprocess

DARK, LITE, HIC = "/usr/share/icons/Papirus-Dark", "/usr/share/icons/Papirus", "/usr/share/icons/hicolor"
HOME = os.path.expanduser("~")
BASE = pathlib.Path(HOME, ".local/share/icons")
DST, TMP = BASE / "Graphite-Peak", BASE / ".Graphite-Peak.tmp"
SIZES = [("16x16", DARK), ("18x18", DARK), ("22x22", DARK), ("24x24", DARK),
         ("32x32", LITE), ("48x48", LITE), ("64x64", LITE)]

LOW, HIGH = (0x3A, 0x40, 0x49), (0xE0, 0xE3, 0xE7)
GLYPH, ACC = "#c9cdd2", "#e0a03a"
FOLDER = {"5294e2": "#5b626d", "4877b1": "#434952", "e4e4e4": "#c9cdd2", "1d344f": "#23272d"}
SCHEME = {"dfdfdf": GLYPH, "4285f4": GLYPH, "4caf50": GLYPH, "ff9800": ACC, "f44336": ACC}
HEX = re.compile(r"#([0-9a-fA-F]{6}|[0-9a-fA-F]{3})\b")

def full(h): return (h if len(h) == 6 else "".join(c*2 for c in h)).lower()
def luma(h): return 0.2126*int(h[:2], 16) + 0.7152*int(h[2:4], 16) + 0.0722*int(h[4:], 16)
def ramp(t): return "#%02x%02x%02x" % tuple(round(a + (b-a)*t) for a, b in zip(LOW, HIGH))

def tone(t):
    ys = [luma(full(h)) for h in HEX.findall(t)]
    if not ys: return t
    lo, span = min(ys), max(ys) - min(ys)
    def sub(m):
        y = luma(full(m[1]))
        return ramp((y/255 if span < 12 else (y-lo)/span) ** 0.8)
    return HEX.sub(sub, t)

def table(t, tab): return HEX.sub(lambda m: tab.get(full(m[1]), m[0]), t)

def folder(t, name):
    t = table(t, FOLDER)
    if name.endswith("-open"): t = t.replace(FOLDER["e4e4e4"], ACC)
    return t

names = set()
for d in ("/usr/share/applications", HOME + "/.local/share/applications", HOME + "/Desktop"):
    for f in glob.glob(d + "/**/*.desktop", recursive=True):
        cp = configparser.RawConfigParser(strict=False)
        try:
            cp.read(f, encoding="utf-8"); ic = cp.get("Desktop Entry", "Icon", fallback="").strip()
        except Exception:
            continue
        if ic and "/" not in ic: names.add(ic)

PLACES = ("folder", "user-", "inode-", "network", "trash", "start-here", "distributor-logo",
          "computer", "drive-", "media-", "emblem-")
COLOURED = re.compile(r"^folder-(black|blue|bluegrey|breeze|brown|carmine|cyan|darkcyan|deeporange|green|grey|indigo|"
                      r"magenta|nordic|orange|palebrown|paleorange|pink|red|teal|violet|white|yaru|yellow)(-|$)")

DRAWN = {"graphite-peak", "org.xfce.panel.showdesktop", "clipman", "xfce4-clipman-plugin", "org.xfce.clipman"}

def wanted(cat, b):
    if b in DRAWN: return False
    if cat == "panel": return True
    if cat == "categories": return b in names or b.startswith(("applications-", "preferences-", "xfce", "org.xfce"))
    if cat in ("apps", "status"): return b in names or b.startswith(("xfce", "org.xfce", "xfsm-", "system-", "preferences-")) or b == "avatar-default"
    return b.startswith(PLACES) and not COLOURED.match(b)

shutil.rmtree(TMP, ignore_errors=True); TMP.mkdir(parents=True)
idx = pathlib.Path(DARK, "index.theme").read_text(encoding="utf-8")
idx = re.sub(r"(?m)^Name=.*", "Name=Graphite-Peak", idx, count=1)
idx = re.sub(r"(?m)^Comment=.*", "Comment=Graphite Monolith v3 icons", idx, count=1)
idx = re.sub(r"(?m)^Inherits=.*", "Inherits=Papirus-Dark,breeze-dark,hicolor", idx, count=1)
(TMP / "index.theme").write_text(idx, encoding="utf-8")

n = 0
for size, root in SIZES:
    for cat in ("apps", "categories", "places", "devices", "status", "panel"):
        out = TMP / size / cat
        for f in glob.glob(f"{root}/{size}/{cat}/*.svg"):
            b = os.path.basename(f)[:-4]
            if not wanted(cat, b): continue
            try: t = pathlib.Path(f).read_text(encoding="utf-8", errors="ignore")
            except OSError: continue
            if "ColorScheme-Text" in t or cat == "panel": t = table(t, SCHEME)
            elif cat == "places" and re.search("5294e2|4877b1", t): t = folder(t, b)
            else: t = tone(t)
            out.mkdir(parents=True, exist_ok=True)
            (out / (b + ".svg")).write_text(t, encoding="utf-8"); n += 1
    for f in glob.glob(f"{HIC}/{size}/status/*-status.svg"):
        out = TMP / size / "status"; out.mkdir(parents=True, exist_ok=True)
        (out / os.path.basename(f)).write_text(tone(pathlib.Path(f).read_text(encoding="utf-8", errors="ignore")), encoding="utf-8"); n += 1

# تطبيقات الويب من كروم تأتي PNG ملوّنة
for size in ("16x16", "32x32", "48x48", "64x64"):
    for f in glob.glob(f"{HOME}/.local/share/icons/hicolor/{size}/apps/chrome-*.png"):
        out = TMP / size / "apps"; out.mkdir(parents=True, exist_ok=True)
        if subprocess.run(["magick", f, "-colorspace", "Gray", "-colorspace", "sRGB", "-fill", "#8B9098", "-tint", "35",
                           str(out / os.path.basename(f))]).returncode == 0: n += 1

# أيقونات مرسومة للهوية: 24×24
def svg(body): return f'<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">{body}</svg>'
CUSTOM = {
    # رمز القمة: زر القائمة
    "graphite-peak": svg('<path d="M3.5 20 9 9.2 11 8 14 3l3.2 10.2L18 14l2.5 6Z" fill="none" stroke="#e8e8e6" stroke-width="1.7" stroke-linejoin="round"/>'
                         f'<path d="m8 12.4 4.6-3 3 8.2" fill="none" stroke="#8b9098" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>'),
    "org.xfce.panel.showdesktop": svg(f'<rect x="4.8" y="6.3" width="14.4" height="11.4" rx="1.6" fill="none" stroke="{GLYPH}" stroke-width="1.5"/><path d="M8.5 14.8h7" stroke="{GLYPH}" stroke-width="1.5" stroke-linecap="round"/>'),
    "clipman": svg(f'<path fill="{GLYPH}" fill-rule="evenodd" d="M9 3.5h6v1.7h2.4A1.6 1.6 0 0 1 19 6.8v12.1a1.6 1.6 0 0 1-1.6 1.6H6.6A1.6 1.6 0 0 1 5 18.9V6.8a1.6 1.6 0 0 1 1.6-1.6H9Zm-.8 6.2v1.5h7.6V9.7Zm0 3.6v1.5h5.2v-1.5Z"/>'),
}
ALIAS = {"clipman": ["xfce4-clipman-plugin", "org.xfce.clipman", "clipman-symbolic", "xfce4-clipman-plugin-symbolic", "org.xfce.clipman-symbolic"]}
for size in ("16x16", "22x22", "24x24", "32x32", "48x48"):
    out = TMP / size / "apps"; out.mkdir(parents=True, exist_ok=True)
    for k, v in CUSTOM.items():
        for name in [k] + ALIAS.get(k, []):
            (out / (name + ".svg")).write_text(v, encoding="utf-8")
AV = pathlib.Path(__file__).with_name("graphite-avatar.svg")
for size in ("22x22", "24x24", "32x32", "48x48"):
    if AV.exists():
        out = TMP / size / "status"; out.mkdir(parents=True, exist_ok=True); shutil.copy(AV, out / "avatar-default.svg")

shutil.rmtree(DST, ignore_errors=True); TMP.rename(DST)
subprocess.run(["gtk-update-icon-cache", "-q", "-t", "-f", str(DST)])
print("أيقونات:", n)
