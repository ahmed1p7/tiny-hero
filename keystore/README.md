# Keystore — مفتاح توقيع الـ APK

هذا **مفتاح تجريبي عام** لتوقيع حزم اللعبة، وهو المسؤول عن إمكانية "التحديث التلقائي"
داخل اللعبة (أندرويد يسمح بالتحديث فقط إذا وقعت النسخة الجديدة بنفس المفتاح).

- الملف: `tinyhero.keystore.b64` (نسخة نصية base64 من `tinyhero.keystore`)
- الاسم المستعار (alias): `tinyhero`
- كلمة مرور المخزن والمفتاح: `tinyhero2024`

> **للاستخدام الجدي**: أنشئ مفتاحك الخاص واحفظه بسرية، ثم ضعه في GitHub Secrets
> واستبدل خطوة `Restore signing keystore` في `.github/workflows/android.yml`.
> تذكر: تغيير المفتاح يمنع التحديث المباشر للمستخدمين الحاليين (يجب حذف التطبيق وإعادة تثبيته).

> **Demo signing key** committed so GitHub Actions can produce consistently
> signed APKs (Android only installs updates signed with the SAME key).
> Replace with your own secret keystore for serious distribution.
