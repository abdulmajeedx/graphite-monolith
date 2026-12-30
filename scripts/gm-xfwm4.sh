#!/usr/bin/env bash
# GraphiteMonolith — مولّد سمة xfwm4
set -euo pipefail

BASE=#101417   # قاعدة: إطار النافذة غير النشطة، يذوب في سطح المكتب
SURF=#16191D   # سطح: شريط عنوان النافذة النشطة
PRE=#23262C    # تمرير المؤشر
PRS=#2D3035    # ضغط
GL_A=#9AA0A8   # رمز الزر (نشط)
GL_I=#454951   # رمز الزر (خامل)
GL_H=#E8E8E6   # رمز الزر (تمرير/ضغط)
ACC=#E0A03A    # عنبر — مصدر الضوء الوحيد

H=30           # ارتفاع شريط العنوان
T="${GM_XFWM4_OUT:-$HOME/.themes/GraphiteMonolith/xfwm4}"

rm -rf "$T"; mkdir -p "$T"

# ---------- شرائح شريط العنوان + الزوايا العلوية ----------
title_svg() { # $1=width $2=bg $3=lit(1|0)
  local w=$1 bg=$2 lit=$3
  printf '<svg xmlns="http://www.w3.org/2000/svg" width="%s" height="%s" viewBox="0 0 %s %s">\n' "$w" "$H" "$w" "$H"
  printf '  <rect width="%s" height="%s" fill="%s"/>\n' "$w" "$H" "$bg"
  [ "$lit" = 1 ] && printf '  <rect width="%s" height="2" fill="%s"/>\n' "$w" "$ACC"
  printf '</svg>\n'
}

# خط القمة: الشريحة 3 (تحت النص) مضاءة، و2 و4 تتلاشيان، و1 و5 بلا ضوء
fade_svg() { # $1=من $2=إلى (شفافية)
  printf '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="%s" viewBox="0 0 48 %s">\n' "$H" "$H"
  printf '  <defs><linearGradient id="g" x1="0" x2="1" y1="0" y2="0"><stop offset="0" stop-color="%s" stop-opacity="%s"/><stop offset="1" stop-color="%s" stop-opacity="%s"/></linearGradient></defs>\n' "$ACC" "$1" "$ACC" "$2"
  printf '  <rect width="48" height="%s" fill="%s"/>\n  <rect width="48" height="2" fill="url(#g)"/>\n</svg>\n' "$H" "$SURF"
}
title_svg 2 "$SURF" 0 > "$T/title-1-active.svg"
fade_svg 0 1          > "$T/title-2-active.svg"
title_svg 2 "$SURF" 1 > "$T/title-3-active.svg"
fade_svg 1 0          > "$T/title-4-active.svg"
title_svg 2 "$SURF" 0 > "$T/title-5-active.svg"
for n in 1 2 3 4 5; do
  title_svg 2 "$BASE" 0 > "$T/title-$n-inactive.svg"
done
for c in top-left top-right; do
  title_svg 1 "$SURF" 0 > "$T/$c-active.svg"
  title_svg 1 "$BASE" 0 > "$T/$c-inactive.svg"
done

# ---------- حدود 1px ----------
solid() { # $1=w $2=h $3=fill
  printf '<svg xmlns="http://www.w3.org/2000/svg" width="%s" height="%s" viewBox="0 0 %s %s"><rect width="%s" height="%s" fill="%s"/></svg>\n' \
    "$1" "$2" "$1" "$2" "$1" "$2" "$3"
}
solid 1 2 "$SURF" > "$T/left-active.svg";          solid 1 2 "$BASE" > "$T/left-inactive.svg"
solid 1 2 "$SURF" > "$T/right-active.svg";         solid 1 2 "$BASE" > "$T/right-inactive.svg"
solid 2 1 "$SURF" > "$T/bottom-active.svg";        solid 2 1 "$BASE" > "$T/bottom-inactive.svg"
solid 1 1 "$SURF" > "$T/bottom-left-active.svg";   solid 1 1 "$BASE" > "$T/bottom-left-inactive.svg"
solid 1 1 "$SURF" > "$T/bottom-right-active.svg";  solid 1 1 "$BASE" > "$T/bottom-right-inactive.svg"

# ---------- الأزرار ----------
glyph() { # $1=name -> مسار/أشكال بلون currentColor عبر stroke="GC"
  case "$1" in
    menu)             echo '<path d="M9 10h10M9 14h10M9 18h10" stroke="GC" stroke-width="1.3" stroke-linecap="round" fill="none"/>' ;;
    hide)             echo '<path d="M9 18h10" stroke="GC" stroke-width="1.4" stroke-linecap="round" fill="none"/>' ;;
    maximize)         echo '<rect x="9.7" y="9.7" width="8.6" height="8.6" rx="1" stroke="GC" stroke-width="1.3" fill="none"/>' ;;
    maximize-toggled) echo '<path d="M11.5 11.5h6.8v6.8" stroke="GC" stroke-width="1.3" stroke-linejoin="round" fill="none"/><rect x="9.7" y="9.7" width="6.8" height="6.8" rx="1" stroke="GC" stroke-width="1.3" fill="none"/>' ;;
    close)            echo '<path d="M10 10l8 8M18 10l-8 8" stroke="GC" stroke-width="1.4" stroke-linecap="round" fill="none"/>' ;;
    shade)            echo '<path d="M10 16l4-4 4 4" stroke="GC" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round" fill="none"/>' ;;
    shade-toggled)    echo '<path d="M10 12l4 4 4-4" stroke="GC" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round" fill="none"/>' ;;
    stick)            echo '<circle cx="14" cy="14" r="3.4" stroke="GC" stroke-width="1.3" fill="none"/>' ;;
    stick-toggled)    echo '<circle cx="14" cy="14" r="3.6" fill="GC"/>' ;;
  esac
}

button_svg() { # $1=glyph-name $2=state
  local name=$1 st=$2 bg lit gc pill=""
  case "$st" in
    active)   bg=$SURF; lit=0; gc=$GL_A ;;
    inactive) bg=$BASE; lit=0; gc=$GL_I ;;
    prelight) bg=$SURF; lit=0; gc=$GL_H
              if [ "$name" = close ]; then
                pill="<rect x=\"3\" y=\"4\" width=\"22\" height=\"21\" rx=\"5\" fill=\"$ACC\"/>"; gc=$BASE
              else
                pill="<rect x=\"3\" y=\"4\" width=\"22\" height=\"21\" rx=\"5\" fill=\"$PRE\"/>"
              fi ;;
    pressed)  bg=$SURF; lit=0; gc=$GL_H
              if [ "$name" = close ]; then
                pill="<rect x=\"3\" y=\"4\" width=\"22\" height=\"21\" rx=\"5\" fill=\"$ACC\" fill-opacity=\".78\"/>"; gc=$BASE
              else
                pill="<rect x=\"3\" y=\"4\" width=\"22\" height=\"21\" rx=\"5\" fill=\"$PRS\"/>"
              fi ;;
  esac
  {
    printf '<svg xmlns="http://www.w3.org/2000/svg" width="%s" height="%s" viewBox="-1 -1 30 30">\n' "$H" "$H"
    printf '  <rect x="-1" y="-1" width="%s" height="%s" fill="%s"/>\n' "$H" "$H" "$bg"
    [ -n "$pill" ] && printf '  %s\n' "$pill"
    [ "$lit" = 1 ] && printf '  <rect width="%s" height="2" fill="%s"/>\n' "$H" "$ACC"
    printf '  %s\n' "$(glyph "$name" | sed "s/GC/$gc/g")"
    printf '</svg>\n'
  }
}

for name in menu hide maximize maximize-toggled close shade shade-toggled stick stick-toggled; do
  for st in active inactive prelight pressed; do
    button_svg "$name" "$st" > "$T/$name-$st.svg"
  done
done

# ---------- themerc ----------
cat > "$T/themerc" <<'EOF'
# GraphiteMonolith — سبيكة واحدة، مصدر ضوء واحد.
# النافذة النشطة وحدها تحمل خط القمة العنبري فوق عنوانها؛
# غير النشطة تتخذ لون القاعدة نفسه فتذوب في سطح المكتب.
active_text_color=#E8E8E6
inactive_text_color=#6E7379
title_shadow_active=false
title_shadow_inactive=false
full_width_title=false
title_vertical_offset_active=1
title_vertical_offset_inactive=1
title_horizontal_offset=0
button_offset=3
button_spacing=0
shadow_delta_height=3
shadow_delta_width=0
shadow_delta_x=0
shadow_delta_y=-4
shadow_opacity=70
show_app_icon=false
show_popup_shadow=true
EOF

echo "built: $(ls "$T" | wc -l) files in $T"
