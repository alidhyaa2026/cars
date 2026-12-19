# معارض العراق الإلكترونية للسيارات — Iraq Car ZNZ

مشروع بداية متكامل لتطبيق Flutter متعدد المنصات (Android + Web) مع موقع ويب عربي ولوحة إدارة، موجّه لسوق السيارات داخل العراق.

## محتويات المستودع

- `lib/`: تطبيق Flutter RTL، تصفح وبحث، تفاصيل الإعلان، التسجيل برمز SMS، إضافة السيارة على أربع خطوات، المعارض، الملف الشخصي، طلب سيارة، المفضلة والتنبيهات.
- `site/index.html`: واجهة ويب عربية متجاوبة للتصفح والإعلانات.
- `site/admin.html`: لوحة إدارة للمراجعة والبلاغات وتوثيق المعارض.
- `supabase/schema.sql`: مخطط قاعدة البيانات وسياسات RLS وStorage والدوال.
- `.github/workflows/build-apk.yml`: إنشاء APK وتطبيق Flutter للويب تلقائياً على GitHub Actions عند push إلى `main` أو `master` أو يدوياً.

## إعداد Supabase قبل التشغيل

1. أنشئ مشروع Supabase مخصصاً لهذا التطبيق أو جهّز ترحيلاً متوافقاً مع قاعدة حالية. المخطط هنا جديد ويستخدم جداول `profiles`, `showrooms`, `cars` وغيرها؛ لا تشغّل الملف عشوائياً على قاعدة إنتاج موجودة فيها جداول سابقة بالاسم نفسه.
2. راجع `supabase/schema.sql` ثم نفّذه في SQL Editor مرة واحدة على قاعدة فارغة. الملف ينشئ الجداول والسياسات ودوال الإدارة، لكنه لا يبرمج جدولة انتهاء الإعلانات تلقائياً؛ فعّل `pg_cron` وجدول `public.expire_car_listings()` يومياً من إعدادات المشروع إن كانت الإضافة متاحة.
3. فعّل تسجيل الدخول بالهاتف وأعد إعداد مزود SMS في Supabase. قد يفرض المزود رسوماً على الرسائل حتى لو كانت حزم التطبيق مجانية.
4. مفاتيح العميل العامة الحالية موجودة في `lib/app_config.dart` و`site/config.js` لتسهيل البدء اعتماداً على إعدادات Supabase الواردة في سياق المشروع. استخدم `SUPABASE_URL` و`SUPABASE_ANON_KEY` كـ `--dart-define` عند تغيير البيئة. مفتاح anon/publishable مصمم للاستخدام من العميل مع RLS؛ لا تضع أبداً مفتاح `service_role` في التطبيق أو الموقع.
5. أنشئ حساب مدير من Supabase Auth بالبريد وكلمة المرور. من SQL Editor، عطّل مؤقتاً trigger الحماية، أنشئ سجل الملف الشخصي كمدير بالـ UUID الصحيح من `auth.users`، ثم أعد تفعيل الحماية فوراً:

   ```sql
   alter table public.profiles disable trigger profiles_role_guard;
   insert into public.profiles (id, full_name, phone, governorate, account_type)
   select id, 'مدير المنصة', '+9647700000000', 'بغداد', 'admin'
   from auth.users where email = 'ADMIN_EMAIL'
   on conflict (id) do update set account_type = 'admin';
   alter table public.profiles enable trigger profiles_role_guard;
   ```

   غيّر البريد والاسم ورقم الهاتف إلى بياناتك. نفّذ الإعداد بصلاحية قاعدة البيانات الموثوقة؛ لا يمكن ترقية الحساب إلى مدير من التطبيق. لوحة الإدارة تستخدم تسجيل Supabase بالبريد وكلمة المرور ثم تتحقق من دور الحساب.

> تنبيه تكامل: هذه الملفات تتصل بمشروع Supabase الذي زُوّدنا بإعداداته، لكن لم يتم تشغيل SQL أو الكتابة إلى القاعدة الحية. المخطط الجديد قد يحتاج ترحيلاً إذا كانت قاعدة ذلك المشروع تحتوي جداول سابقة. كذلك موافقة الدفع والإشعارات داخل التطبيق تعمل عبر قاعدة البيانات، أما إرسال رسائل واتساب تلقائياً فيحتاج WhatsApp Business API أو خدمة وسيطة ولم يتم تفعيلها هنا.

## تشغيل تطبيق Flutter

تحتاج Flutter stable وAndroid SDK وJava 21. من مجلد المشروع:

```powershell
flutter pub get
flutter run
```

لإنشاء APK محلياً:

```powershell
flutter build apk --release --android-skip-build-dependency-validation
```

يمكن تمرير بيئة مختلفة هكذا:

```powershell
flutter build apk --release --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_KEY --android-skip-build-dependency-validation
```

لا يحتوي المشروع على مجلد Android مُولّد حالياً؛ سير العمل ينشئ هيكل Android مؤقتاً في GitHub Actions. لبناء محلي، نفّذ `flutter create --platforms=android --org com.iraqcarznz --project-name iraq_car_znz .` مرة واحدة من مجلد المشروع إذا لم يوجد `android/`.

## تشغيل تطبيق الويب ولوحة الإدارة

يُنشأ تطبيق Flutter للمتصفح ضمن artifact باسم `iraq-car-znz-flutter-web`. كما يمكن نشر مجلد `site/` كواجهة تسويقية مستقلة ولوحة إدارة على استضافة ملفات ثابتة مجانية تدعم HTTPS؛ افتح `index.html` للموقع و`admin.html` للوحة الإدارة. أضف رابط الموقع المنشور إلى إعدادات Redirect URLs في Supabase عند الحاجة.

## حدود النسخة الأولية

- الدفع يدوي عبر رفع الإيصال ومراجعته من لوحة الإدارة؛ لا توجد بوابة دفع أو تحقق آلي من التحويل.
- لا يوجد إرسال SMS أو واتساب من التطبيق بذاته؛ يتطلب مزود خدمة وضبطه في Supabase/WhatsApp.
- توجد بيانات مجمعة ومخطط أحداث للمشاهدات، لكن بعض الإحصائيات التفصيلية وبوستر المشاركة الآلي تحتاج استكمال تسجيل الأحداث/توليد الصورة.
- لوحة الإدارة تتطلب إعداد حساب مدير يدويّاً قبل الاستخدام.
- لا يمكن بناء APK في بيئة إعداد هذا المشروع حالياً لعدم توفر Flutter/Dart/Java محلياً؛ GitHub Actions هو مسار البناء المجهز.



