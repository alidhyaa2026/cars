
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/iraq_catalog.dart';
import '../services/car_service.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _district = TextEditingController();
  final _showroomName = TextEditingController();
  final _showroomAddress = TextEditingController();

  String _governorate = IraqCatalog.governorates.first;
  String _role = 'individual';
  String? _phoneForCode;
  User? _user;

  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    _name.dispose();
    _district.dispose();
    _showroomName.dispose();
    _showroomAddress.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    if (_phone.text.replaceAll(RegExp(r'\D'), '').length < 10) {
      setState(() {
        _error = 'أدخل رقم هاتف عراقي صحيحاً.';
      });
      return;
    }

    await _run(() async {
      await CarService.requestPhoneCode(_phone.text);

      if (!mounted) return;

      setState(() {
        _phoneForCode = _phone.text.trim();
        _error = null;
      });
    });
  }

  Future<void> _verifyCode() async {
    if (_code.text.trim().length < 4) {
      setState(() {
        _error = 'أدخل رمز التحقق الذي وصلك برسالة.';
      });
      return;
    }

    await _run(() async {
      final user = await CarService.verifyPhoneCode(
        _phoneForCode ?? _phone.text,
        _code.text,
      );

      final existing = await CarService.loadProfile(user.id);

      if (!mounted) return;

      if (existing != null) {
        Navigator.pop(context, existing);
        return;
      }

      setState(() {
        _user = user;
        _error = null;
        _phone.text = _phoneForCode ?? _phone.text;
      });
    });
  }

  Future<void> _saveProfile() async {
    if (_user == null) return;

    if (_name.text.trim().length < 2) {
      setState(() {
        _error = 'اكتب اسمك الكامل.';
      });
      return;
    }

    if (_role == 'showroom' &&
        (_showroomName.text.trim().isEmpty ||
            _showroomAddress.text.trim().isEmpty)) {
      setState(() {
        _error = 'أكمل اسم المعرض وعنوانه.';
      });
      return;
    }

    await _run(() async {
      await CarService.saveProfile(
        uid: _user!.id,
        fullName: _name.text,
        phone: _phoneForCode ?? _phone.text,
        governorate: _governorate,
        role: _role,
        district: _district.text,
      );

      if (_role == 'showroom') {
        await CarService.client.from('showrooms').upsert({
          'owner_id': _user!.id,
          'name': _showroomName.text.trim(),
          'governorate': _governorate,
          'address': _showroomAddress.text.trim(),
          'phone_whatsapp': CarService.normalizeIraqiPhone(
            _phoneForCode ?? _phone.text,
          ),
          'is_verified': false,
        }, onConflict: 'owner_id');
      }

      final profile = await CarService.loadProfile(_user!.id);

      if (profile == null) {
        throw Exception('تعذر إنشاء ملف المستخدم.');
      }

      if (mounted) {
        Navigator.pop(context, profile);
      }
    });
  }

  Future<void> _run(Future<void> Function() task) async {
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await task();
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'تعذر إكمال العملية. ${e.toString()}';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = _user != null
        ? 2
        : _phoneForCode != null
            ? 1
            : 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الدخول إلى حسابك'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF102B55),
                      Color(0xFF245580),
                    ],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'أهلاً بك في سوق السيارات العراقي',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 21,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'تصفّح بدون حساب. سجّل برقم هاتفك لحفظ المفضلة أو نشر سيارتك.',
                      style: TextStyle(
                        color: Colors.white70,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // مؤشر مراحل التسجيل
                    Row(
                      children: List.generate(
                        3,
                        (i) => Expanded(
                          child: Container(
                            margin: const EdgeInsetsDirectional.only(
                              end: 6,
                            ),
                            height: 4,
                            decoration: BoxDecoration(
                              color: i <= step
                                  ? const Color(0xFF47C795)
                                  : Colors.white24,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // المرحلة الأولى: إدخال رقم الهاتف
              if (_user == null && _phoneForCode == null) ...[
                const Text(
                  'رقم هاتفك العراقي',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'نرسل لك رمز تحقق برسالة SMS. يبدأ الرقم بـ 07 أو +964.',
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 18),

                TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.phone_android),
                    hintText: '0770 123 4567',
                  ),
                ),

                const SizedBox(height: 14),

                _primaryButton(
                  'إرسال رمز التحقق',
                  Icons.sms_outlined,
                  _sendCode,
                ),

              // المرحلة الثانية: التحقق من الرمز
              ] else if (_user == null) ...[
                Text(
                  'أدخل الرمز المرسل إلى ${_phoneForCode ?? ''}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),

                TextField(
                  controller: _code,
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  maxLength: 6,
                  decoration: const InputDecoration(
                    labelText: 'رمز التحقق',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                ),

                const SizedBox(height: 10),

                _primaryButton(
                  'تحقق وتابع',
                  Icons.verified_user_outlined,
                  _verifyCode,
                ),

                TextButton(
                  onPressed: _busy
                      ? null
                      : () {
                          setState(() {
                            _phoneForCode = null;
                            _code.clear();
                            _error = null;
                          });
                        },
                  child: const Text('تغيير رقم الهاتف'),
                ),

              // المرحلة الثالثة: إنشاء الملف الشخصي
              ] else ...[
                const Text(
                  'كمّل ملفك الشخصي',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 13),

                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'الاسم الكامل',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),

                const SizedBox(height: 11),

                TextField(
                  controller: _phone,
                  readOnly: true,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'رقم الهاتف المؤكد',
                    prefixIcon: Icon(Icons.verified_outlined),
                  ),
                ),

                const SizedBox(height: 11),

                DropdownButtonFormField<String>(
                  value: _governorate,
                  decoration: const InputDecoration(
                    labelText: 'المحافظة',
                  ),
                  items: IraqCatalog.governorates.map((g) {
                    return DropdownMenuItem(
                      value: g,
                      child: Text(g),
                    );
                  }).toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _governorate = v;
                      });
                    }
                  },
                ),

                const SizedBox(height: 11),

                TextField(
                  controller: _district,
                  decoration: const InputDecoration(
                    labelText: 'القضاء أو الناحية (اختياري)',
                  ),
                ),

                const SizedBox(height: 15),

                const Text(
                  'نوع الحساب',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 8),

                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'individual',
                      label: Text('فرد'),
                    ),
                    ButtonSegment(
                      value: 'showroom',
                      label: Text('معرض'),
                    ),
                  ],
                  selected: {_role},
                  onSelectionChanged: (value) {
                    setState(() {
                      _role = value.first;
                    });
                  },
                ),

                if (_role == 'showroom') ...[
                  const SizedBox(height: 12),

                  TextField(
                    controller: _showroomName,
                    decoration: const InputDecoration(
                      labelText: 'اسم المعرض',
                    ),
                  ),

                  const SizedBox(height: 10),

                  TextField(
                    controller: _showroomAddress,
                    decoration: const InputDecoration(
                      labelText: 'العنوان الكامل',
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'تظهر شارة التوثيق بعد مراجعة الإدارة لمعلومات المعرض.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                _primaryButton(
                  'إنشاء الحساب',
                  Icons.check_circle_outline,
                  _saveProfile,
                ),
              ],

              // رسائل الخطأ
              if (_error != null) ...[
                const SizedBox(height: 13),

                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              ],

              if (_busy)
                const Padding(
                  padding: EdgeInsets.all(14),
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                ),

              const SizedBox(height: 30),

              const Text(
                'باستخدامك الخدمة، لا تدفع قبل فحص السيارة والتحقق من مستنداتها.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _primaryButton(
    String label,
    IconData icon,
    VoidCallback action,
  ) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: _busy ? null : action,
        icon: Icon(icon),
        label: Text(label),
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          backgroundColor: const Color(0xFF11845D),
          foregroundColor: Colors.white,
        ),
      ),
    );
  }
}
