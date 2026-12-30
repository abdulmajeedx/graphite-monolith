# Graphite Monolith

ثيم داكن كامل لـ Arch Linux + XFCE: جرافيت بارد، ولون واحد فقط (`#E0A03A`) يعني «التركيز أو التنبيه».

![سطح المكتب](docs/screenshot.png)

![قائمة التطبيقات](docs/menu.png)

## ما يشمله
- الشريط والقائمة والنوافذ والإشعارات والطرفية، وألوان GTK 3/4 وQt 5/6.
- أيقونات `Graphite-Peak`، تُولَّد على جهازك من Papirus.
- ويدجت conky للساعة وحالة النظام.
- اختياري: شاشة الدخول (LightDM) وقائمة GRUB.

## التنصيب
```bash
./install.sh                 # الحزم + الثيم
./install.sh --no-packages   # الثيم فقط
./install.sh --greeter       # مع شاشة الدخول
```
يحفظ المنصِّب إعداداتك الحالية أولاً، ثم **يستبدل** إعدادات الشريط والقائمة والنوافذ. سجّل الخروج والدخول بعده.

ثيم GRUB منفصل لأنه يعدّل ملفات الإقلاع. يحفظ نسخة منها، ولا يطبّق الجديد إلا إن نجح فحصه:
```bash
./scripts/grub-theme.sh
```

## التراجع
```bash
graphite-rollback list
graphite-rollback restore <اسم>
```

## إضافات
- بعد تثبيت برامج جديدة، أعد توليد الأيقونات: `python3 ~/.local/share/graphite-monolith/peak-icons.py`
- ألوان Chrome: أغلق المتصفح ثم شغّل `scripts/chrome-theme.py`.

## الألوان
| الدور | اللون |
|---|---|
| القاعدة | `#101417` |
| السطح | `#16191D` |
| النص | `#E8E8E6` |
| التركيز | `#E0A03A` |

## المصادر
- الخطوط: [Noto](https://fonts.google.com/noto) و[Cascadia Code](https://github.com/microsoft/cascadia-code)، برخصة SIL OFL 1.1. تُثبَّت من مستودعات Arch، ولا ملفات خطوط هنا.
- الأيقونات: [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme) (GPL-3.0)، تُعدَّل محلياً ولا تُوزَّع هنا.
- الخلفية مولَّدة بالذكاء الاصطناعي.

صُمّم واختُبر على شاشة 1366×768.

## الرخصة
[MIT](LICENSE). الأيقونات المولَّدة من Papirus تبقى تحت GPL-3.0.
