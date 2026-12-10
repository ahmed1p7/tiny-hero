# ⚔️ Tiny Hero — بطل صغير، ملحمة كبيرة

لعبة **أكشن RPG بنمط النجاة (Survivor)** مبنية بالكامل بـ **Godot 4 / GDScript** — متأثرة بـ *Vampire Survivors* و *Tiny Fantasy: Epic Action*.

البطل يتحرك أنت… والسيف يقاتل وحده. انجُ من موجات الأعداء المتصاعدة لمدة **10 دقائق** ثم اهزم **التنين القديم** لتنتصر!

> **Eng**: A complete top-down survivor action RPG for **Godot 4.2+**, fully data-driven, mobile-first (360×640 portrait), with Arabic 🇸🇦 / English 🇬🇧 UI. Survive 10 minutes of escalating hordes and slay the Ancient Dragon.

---

## ▶️ التشغيل — How to run

1. حمّل **Godot 4.2 أو أحدث** (نسخة قياسية، بدون .NET) — [godotengine.org](https://godotengine.org/download)
2. افتح Godot → **Import** → اختر ملف `project.godot` من هذا المستودع.
3. انتظر فهرسة الملفات، ثم اضغط **F5** (أو زر التشغيل).

> عربي: إن لم تظهر الواجهة بالعربية تلقائياً: الإعدادات ⚙ → اللغة → العربية.

- **الحركة**: اسحب بإصبعك في أي مكان (عصا تحكم عائمة) أو WASD/الأسهم.
- **الزر الأصفر (يمين أسفل)**: المهارة القصوى (تبريد 20 ثانية) — أو `Space`.
- **الإيقاف**: زر ❚❚ أعلى اليسار أو `Esc`.
- عند الارتقاء: اختر واحدة من **3 بطاقات** (تخطي = شفاء، إعادة = بطاقات جديدة).

## ✅ المحتوى — Feature checklist

- ☑ هيكل المشروع + البطل + الحركة + الضرب التلقائي (سيف قوس أمامي)
- ☑ 6 أنواع أعداء + نخبة متوهجة (2× صحة) تسقط صناديق كنز = ترقية مجانية
- ☑ نظام الخبرة والأحجار الممغنطة + 3 بطاقات ارتقاء (نادرة/ملحمية/أسطورية) + إعادة اختيار ×2 + تخطي
- ☑ **8 مهارات فعّالة ×5 مستويات** + **8 سلبيات** + **8 تطورات كبرى** (سيف→موجة فولاذية… إلخ)
- ☑ زعماء كل 2.5 دقيقة بأربعة أنماط هجوم + **الزعيم الأخير** عند 10:00 + شريط حياة ضخم
- ☑ 3 شخصيات (فارس/ساحر/صياد) بمهارات قصوى مختلفة — تُفتح بالعملات
- ☑ 3 خرائط (غابة/صحراء/جليد): لوحة ألوان وأعداء وزعيم مختلف لكل خريطة
- ☑ متجر دائم (صحة/ضرر/خبرة/حظ/إعادة اختيار) + **حفظ JSON** في `user://save.json`
- ☑ الأداء: تجميع كائنات (Object pooling) لكل الأعداء/القذائف/الأحجار/الجزيئات، أرضية مخبوزة كصورة واحدة، فصل فيزيائي شبكي — هدف 300 عدو @ 60fps
- ☑ الرسوم: لوحة 34 لوناً بظلال بنفسجية (لا أسود صريح)، Sprites 16/32px مكبّرة ×3 مع أطياف محايدة، تحريض/سير/هجوم/وميض إصابة، جزيئات موت، أرقام ضرر ملوّنة (نقد ذهبي أكبر)، Squash & Stretch، اهتزاز كاميرا، Hit-stop، Vignette، تدرّج نهار/ليل، UI بكسلية + خط عربي
- ☑ الصوت: 14 مؤثراً + موسيقى Chiptune للقائمة والمعركة (مولّدة برمجياً) + تحكم بمستوى الصوت
- ☑ **شاشة أي هاتف**: تخطيط مرن (`stretch/aspect=expand`) — اللعبة بتملأ الشاشة بدون أشرطة سوداء، والواجهة بتتثبت على الحواف وبتتجنب نتوء الكاميرا، والكاميرا ما بتطلع برّا الخريطة
- ☑ تصدير Android (اضبط `export_presets.cfg` — تعليمات أدناه)

## 🎨 إعادة توليد الأصول — Regenerating assets

كل الفن والصوت **مولّدان برمجياً** (لا اعتماديات خارجية):

```bash
pip install pillow numpy
python3 tools/generate_sprites.py   # → assets/sprites/ (91 ملف)
python3 tools/generate_audio.py     # → assets/audio/ (16 ملف)
```

عدّل البكسلات في `tools/sprites_core.py` أو الألوان في `PALETTE` وأعد التوليد — أو استبدل الملفات بأصول جاهزة (مثل Kenney CC0) بنفس الأسماء.

## 📱 تصدير Android — Android export

1. Godot → **Editor → Manage Export Templates** → نزّل قوالب 4.2.
2. ثبّت **Android Studio / JDK 17 + SDK** واضبط مساراتها في Editor Settings.
3. Project → Export → اختر preset **Android** الموجود في `export_presets.cfg` → **Export Project**.
4. (مطلوب للنشر) أنشئ مخزن مفاتيح Keystore وضع بصمة الحزمة في preset.

الإعدادات الجاهزة: عمودي (portrait)، `arm64-v8a` + `armeabi-v7a`، اسم الحزمة `com.tinyhero.game`.

---

## 🤖 البناء الآلي — CI/CD

المستودع فيه GitHub Actions يبني الـ APK ويوقّعه **بمفتاح واحد ثابت** محفوظ كـ GitHub Secret
(مو بالمستودع — شوف `keystore/README.md`).

| الحدث | النتيجة |
|-------|---------|
| Push على `main` | **فحص تلقائي**: يستورد المشروع، يشغّل القائمة الرئيسية، ويجري اختبار دخان لساحة المعركة. ما يبني APK. |
| Push على tag يبدأ بـ `v` (مثل `v1.0.2`) | يبني APK موقّعاً، ينشره كـ **Release**، ويحدّث رقم النسخة داخل اللعبة. |
| تشغيل يدوي (Actions → Run workflow) | نفس المهمة، مع إمكانية تحديد رقم النسخة يدوياً. |

### رقم النسخة — Version stamping

كل بناء يكتب رقم النسخة مباشرة في `version.gd`:

```gdscript
const VERSION := "v1.0.2"
```

و`version/code` في `export_presets.cfg` يتحسب منه (`1.0.2` → `1000002`)، فأندرويد
يقبل التحديث فوق النسخة الأقدم بدل ما يرفضه.

### التحديث التلقائي داخل اللعبة

- `UpdateChecker` (autoload) يقرأ `version.gd` ويقارنه بآخر Release على GitHub.
- إذا في نسخة أحدث، يظهر زر **«تحديث جديد»** في القائمة الرئيسية وفي الإعدادات، مع رقم النسخة.
- الضغط عليه يفتح رابط الـ APK في المتصفح، والتثبيت فوق النسخة القديمة يتم لأن **المفتاح واحد**.
- إذا الشبكة غير متاحة، اللعبة تتجاهل الأمر بدون أي خلل.
- زر **«تحقق من التحديث»** بالإعدادات يطلب فحصاً يدوياً في أي وقت.

## 🗂️ البنية — Structure

```
project.godot            # إعدادات المشروع (360×640, canvas_items, Nearest)
scenes/                  # main_menu / game / player / enemy / boss (tscn)
scripts/autoload/         # DB, EventBus, GameManager, SaveManager, AudioManager, SpriteDB, UpdateChecker
scripts/data/            # كل المحتوى: مهارات/أعداء/شخصيات/خرائط/متجر/نصوص AR+EN
scripts/abilities/       # 8 مهارات + تطوراتها + المهارة القصوى
scripts/ui/              # القوائم، HUD، بطاقات الارتقاء، المتجر، الإعدادات…
scripts/                  # player, enemy, boss, spawner, world, pools, projectile…
shaders/                  # hit_flash, dissolve, wind_sway, vignette, glow
tools/                    # مولدات الفن والصوت (Python)
assets/sprites|audio|fonts # أصول مولّدة + خط عربي (Noto Sans Arabic)
```

## ➕ إضافة مهارة جديدة

`scripts/data/content_abilities.gd` → أضف بطاقة بيانات، وفي `scripts/abilities/` سكربت جدير بالتطور (انسخ `ice.gd` كبداية) + مساره في `player.gd::ABILITY_SCRIPTS` — لا حاجة لتعديل أي نظام أساسي.

---

**License**: MIT — راجع `LICENSE`. الأصول المولّدة والشيفرة حرة الاستخدام.
