# Tiny Hero — Changelog

## Auto-builds
- 🔄 تحديث تلقائي من GitHub: تحسينات، استقرار، وأحدث المحتوى.
- 🔄 Auto build from GitHub: improvements, stability, and the latest content.

## v1.0.1

### إصلاحات — Fixed
- **توقيع ثابت**: الـ CI صار يفكّ مفتاح التوقيع من GitHub Secret (`KEYSTORE_B64`) بدل ما يولّد `debug.keystore` جديد كل بناء — فكل APK موقّع بنفس المفتاح، وأندرويد يسمح بالتحويل فوق النسخة القديمة.
- **رقم النسخة**: الـ workflow صار يكتب رقم النسخة في `version.gd` وفي `version/code` داخل `export_presets.cfg` — واللعبة صارت تقرأ الرقم وتقارنه مع آخر Release.
- **التحديث التلقائي**: أُضيف `UpdateChecker` (autoload) + زر «تحديث جديد» في القائمة الرئيسية والإعدادات + زر «تحقق من التحديث».
- **المشروع كان ما يشتغل أصلاً**: مسار الـ autoloads في `project.godot` كان يشير لملفات غير موجودة (`res://autoload/...` بدل `res://scripts/autoload/...`)، +
  أخطاء parse في `db.gd` و`audio_manager.gd` و`projectile_base.gd` و`fx.gd`، +
  تعارض `gravity` مع `Area2D`، +
  إشارات وأسماء أصناف ناقصة (`Enemy`, `Player`, `Content*`)، +
  `UITheme.rarity_color` بدل `DB.rarity_color`.
- **صور الأبطال والخرائط**: `SpriteDB.texture()` صار يقبل مسار `res://` كامل — كان يتعطّل ويطلع بدون صور للأبطال والخرائط.
- **أصول ميتة**: حُذفت `ui_heart.png` و`ui_skull.png` (ما كان في مكان بيستخدمهم) وتزامنت مولّدات الفن والـ manifest.
- **CI**: job `validate` يفحص المشروع عند كل push (import + تشغيل القائمة + اختبار دخان لساحة المعركة) قبل أي بناء.

### ملاحظة — Note
- الكود كان فيه أخطاء منعته من التشغيل تحت Godot 4.2 أصلاً (مشكلة التوقيع كانت أرمّ منها)؛ كل خطأ فوق صار متحقَّق منه بمحرك Godot 4.2.2 نفسه.
- **Pooling كان مفعّلاً أصلاً** وما يحتاج تفعيل: `scripts/pools.gd` مستخدم للأعداء والقذائف والأحجار والجزيئات. الملفات المذكورة في التقرير القديم (`enemy_base.gd`, `enemy_spawner.gd`, `camera_controller.gd`, `object_pool.gd`, `virtual_joystick.gd`) **غير موجودة** بالمستودع.

## v1.0
- الإصدار الأول الكامل: 8 مهارات + 8 تطورات، 6 أعداء + نخبة، 4 زعماء، 3 شخصيات، 3 خرائط، متجر دائم، حفظ JSON، موسيقى ومؤثرات مولدة، واجهة عربية/إنجليزية.
- Full first release: 8 abilities + 8 evolutions, 6 enemies + elites, 4 bosses, 3 heroes, 3 maps, meta shop, JSON save, generated music & SFX, AR/EN UI.
