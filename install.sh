#!/usr/bin/env bash
# Graphite Monolith — تنصيب لمستخدم واحد. الاستخدام: ./install.sh [--no-packages] [--greeter]
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; PKG=1; GREETER=0
for a in "$@"; do case "$a" in
  --no-packages) PKG=0 ;; --greeter) GREETER=1 ;; *) echo "خيار مجهول: $a"; exit 1 ;; esac; done
[ "$(id -u)" -ne 0 ] || { echo "لا تشغّله بـ root."; exit 1; }
say() { printf '\n\033[1;33m==>\033[0m %s\n' "$*"; }

if [ "$PKG" -eq 1 ]; then say "الحزم"; grep -vE '^\s*(#|$)' "$REPO/packages.txt" | sudo pacman -S --needed -; fi

NAME="before-install-$(date +%Y%m%d-%H%M%S)"
say "نسخة احتياطية: $NAME"; bash "$REPO/scripts/graphite-rollback" save "$NAME"

say "الإعدادات"
xfce4-panel --quit 2>/dev/null || true
pkill -u "$(id -u)" -x xfconfd 2>/dev/null || true; sleep 1      # يكتب ما في ذاكرته عند خروجه، فأوقفه قبل النسخ
(cd "$REPO/config" && find . -type f) | while read -r f; do
  mkdir -p "$HOME/.config/$(dirname "$f")"
  sed "s|@HOME@|$HOME|g" "$REPO/config/$f" > "$HOME/.config/$f"
done
pkill -9 -u "$(id -u)" -x xfconfd 2>/dev/null || true
mkdir -p "$HOME/.themes" "$HOME/.local/share/graphite-monolith" "$HOME/Pictures/wallpapers"
cp -r "$REPO/themes/GraphiteMonolith" "$HOME/.themes/"
cp "$REPO"/scripts/{peak-icons.py,gm-xfwm4.sh,graphite-avatar.svg} "$HOME/.local/share/graphite-monolith/"
install -Dm755 "$REPO/scripts/graphite-rollback" "$HOME/.local/bin/graphite-rollback"
cp "$REPO/wallpapers/graphite-peak.png" "$HOME/Pictures/wallpapers/"
fc-cache -f >/dev/null

say "الأيقونات (تُولَّد من Papirus المنصَّبة)"
python3 "$HOME/.local/share/graphite-monolith/peak-icons.py"

say "الخلفية"
if [ -n "${DISPLAY:-}" ]; then
  for m in $(xrandr --query | awk '/ connected/{print $1}'); do for w in 0 1 2 3; do
    p="/backdrop/screen0/monitor$m/workspace$w"
    xfconf-query -c xfce4-desktop -p "$p/last-image" -n -t string -s "$HOME/Pictures/wallpapers/graphite-peak.png"
    xfconf-query -c xfce4-desktop -p "$p/image-style" -n -t int -s 5
  done; done
else echo "  لا توجد شاشة X؛ اختر الخلفية من إعدادات سطح المكتب."; fi

if [ "$GREETER" -eq 1 ]; then
  say "شاشة الدخول (lightdm-gtk-greeter)"
  G=/usr/share/themes/GraphiteMonolith-greeter; C=/etc/lightdm/lightdm-gtk-greeter.conf
  sudo install -d -m755 "$G" "$G/gtk-3.0"
  sudo install -m644 "$REPO/system/greeter/GraphiteMonolith-greeter/index.theme" "$G/"
  sudo install -m644 "$REPO/system/greeter/GraphiteMonolith-greeter/gtk-3.0/gtk.css" "$G/gtk-3.0/"
  sudo install -Dm644 "$REPO/wallpapers/graphite-peak.png" /usr/share/backgrounds/graphite-peak.png
  sudo install -Dm644 "$REPO/system/greeter/graphite-avatar.svg" /usr/share/pixmaps/graphite-avatar.svg
  if [ -e "$C" ]; then sudo cp -a "$C" "$C.bak-$(date +%Y%m%d-%H%M%S)"; fi
  sudo install -Dm644 "$REPO/system/greeter/lightdm-gtk-greeter.conf" "$C"
fi
say "تم. سجّل الخروج والدخول."
echo "   للرجوع: graphite-rollback restore $NAME"
