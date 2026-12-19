# InstaGlassBar — Liquid Glass لانستقرام ويوتيوب

بار سفلي عائم مبني على **LiquidGlassKit** (Metal: انكسار + حواف لامعة) مع مؤشر عدسة وقائمة تخصيص.

## البناء بـ GitHub Actions
1. أنشئ ريبو جديد على GitHub وارفع كل محتويات هذا المجلد (`git init && git add . && git commit -m init && git push`).
2. تبويب **Actions** → **Build debs** → **Run workflow** (أو يشتغل تلقائياً مع كل push).
3. بعد ما يخلص: **Artifacts → InstaGlassBar-debs**، فيها نسختين: rootful و rootless.

## ماذا يحصل داخل البناء
- `scripts/build_lgk.sh` يبني LiquidGlassKit (shaders + Swift) كـ framework لـ iOS ويحطه داخل `layout/`.
- Theos يبني التويك ويحزم الـ framework معه داخل الـ .deb.
- التويك يحمّل الـ framework وقت التشغيل؛ لو ما لقاه يرجع تلقائياً لـ Blur عادي.

## الاستخدام
ضغطة مطولة على البار داخل انستا أو يوتيوب → قائمة التخصيص.

## ملاحظات
- أقل نظام: iOS 15.
- أسماء الكلاسات: `IGTabBar` لانستا، `YTPivotBarView` ليوتيوب. غيّرها بـ Tweak.xm لو نسختك مختلفة.
- يوتيوب: لو أزرار البار تتحرك بـ Auto Layout بدل الـ frames، الترتيب قد يحتاج تعديل.
- LiquidGlassKit من مشروع DnV1eX — احتفظ بالإشارة لصاحبه ولترخيصه.
