#!/usr/bin/env bash
# يثبّت ثيم GRUB. يولّد خطوطه محلياً من Noto وCascadia، ولا يستبدل grub.cfg إلا بعد فحصه.
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; D=/boot/grub/themes/graphite; CFG=/boot/grub/grub.cfg
[ "$(id -u)" -ne 0 ] || { echo "شغّله بمستخدمك العادي."; exit 1; }
sudo test -f "$CFG" || { echo "لا يوجد $CFG"; exit 1; }
font() { fc-list "$1" file | sed 's/: *$//' | { grep -m1 -E "$2" || true; }; }
R="$(font 'Noto Sans' '/NotoSans-Regular\.')"; B="$(font 'Noto Sans' '/NotoSans-Medium\.')"; M="$(font 'Noto Sans Mono' '/NotoSansMono-Regular\.')"
[ -n "$R" ] && [ -n "$M" ] || { echo "ثبّت noto-fonts أولاً."; exit 1; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
cp "$REPO"/system/grub/graphite/* "$T/"
grub-mkfont -s 16 -n PeakUI    -o "$T/ui16.pf2"   "$R"
grub-mkfont -s 16 -n PeakBold  -o "$T/bold16.pf2" "${B:-$R}"
grub-mkfont -s 14 -n PeakSmall -o "$T/ui14.pf2"   "$R"
grub-mkfont -s 14 -n PeakMono  -o "$T/mono14.pf2" "$M"
[ "${1:-}" = --build-only ] && { trap - EXIT; echo "$T"; exit; }
STAMP="$(date +%Y%m%d-%H%M%S)"
sudo cp -a /etc/default/grub "/etc/default/grub.bak-$STAMP"; sudo cp "$CFG" "$CFG.bak-$STAMP"
sudo install -d -m755 "$D"; sudo install -m644 "$T"/* "$D/"
set_key() { if grep -qE "^#?$1=" /etc/default/grub; then sudo sed -i -E "s|^#?$1=.*|$1=$2|" /etc/default/grub; else echo "$1=$2" | sudo tee -a /etc/default/grub >/dev/null; fi; }
set_key GRUB_THEME "\"$D/theme.txt\""
set_key GRUB_TERMINAL_OUTPUT gfxterm
if sudo grub-mkconfig -o "$CFG.new" && sudo grub-script-check "$CFG.new"; then
  sudo mv "$CFG.new" "$CFG"; echo "تم. للرجوع: انسخ الملفين المنتهيين بـ .bak-$STAMP إلى مكانهما."
else
  sudo cp -a "/etc/default/grub.bak-$STAMP" /etc/default/grub; sudo rm -f "$CFG.new"; echo "فشل الفحص، ولم يتغير ملف الإقلاع."; exit 1
fi
