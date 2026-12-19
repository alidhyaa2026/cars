import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/car_listing.dart';
import '../services/car_service.dart';

class CarDetailsScreen extends StatelessWidget {
  const CarDetailsScreen({super.key, required this.car, required this.profile});
  final CarListing car;
  final Map<String, dynamic>? profile;

  Future<void> _contact(BuildContext context, String scheme) async {
    final phone = CarService.whatsappNumber(car.sellerPhone);
    final uri = scheme == 'whatsapp'
        ? Uri.parse('https://wa.me/$phone?text=${Uri.encodeComponent('السلام عليكم، مهتم بسيارتك ${car.brand} ${car.model} المعروضة على معارض العراق.')}')
        : Uri(scheme: 'tel', path: '+$phone');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (context.mounted) _message(context, 'تعذر فتح تطبيق التواصل.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final specs = <(String, String)>[
      ('الشركة والموديل', '${car.brand} ${car.model}'),
      ('سنة الصنع', '${car.year}'),
      ('المحافظة', '${car.governorate}${car.district.isNotEmpty ? ' · ${car.district}' : ''}'),
      ('نوع اللوحة', car.plateType),
      ('الوارد', car.importSpec),
      ('الحالة', car.condition),
      ('العداد', car.mileage > 0 ? '${car.mileage} ${car.mileageUnit}' : 'غير محدد'),
      ('الوقود', car.fuelType),
      ('ناقل الحركة', car.transmission),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text('${car.brand} ${car.model}'),
        actions: [
          IconButton(tooltip: 'مشاركة الإعلان', onPressed: () => SharePlus.instance.share(ShareParams(title: '${car.brand} ${car.model}', text: '${car.brand} ${car.model} ${car.year}\nالسعر: ${car.formattedPrice}\nالمحافظة: ${car.governorate}\nمعارض العراق الإلكترونية للسيارات')), icon: const Icon(Icons.ios_share_rounded)),
          IconButton(tooltip: 'إبلاغ', onPressed: () => _report(context), icon: const Icon(Icons.flag_outlined)),
        ],
      ),
      bottomNavigationBar: SafeArea(child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
        child: Row(children: [
          Expanded(child: OutlinedButton.icon(onPressed: () => _contact(context, 'phone'), icon: const Icon(Icons.call_outlined), label: const Text('اتصال'))),
          const SizedBox(width: 9),
          Expanded(flex: 2, child: FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: const Color(0xFF11845D)), onPressed: () => _contact(context, 'whatsapp'), icon: const Icon(Icons.chat_rounded), label: const Text('واتساب البائع'))),
        ]),
      )),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
        SizedBox(height: 280, child: PageView.builder(
          itemCount: car.images.isEmpty ? 1 : car.images.length,
          itemBuilder: (context, index) => ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: car.images.isEmpty
                ? const _ImageFallback()
                : Image.network(car.images[index], fit: BoxFit.cover, errorBuilder: (_, __, ___) => const _ImageFallback()),
          ),
        )),
        const SizedBox(height: 18),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${car.brand} ${car.model} ${car.year}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('${car.governorate}${car.district.isNotEmpty ? ' · ${car.district}' : ''}  •  ${_listingAge(car.createdAt)}', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ])),
          IconButton.filledTonal(onPressed: () => _favorite(context), icon: const Icon(Icons.favorite_border_rounded)),
        ]),
        const SizedBox(height: 6),
        Text(car.formattedPrice, style: const TextStyle(fontSize: 26, color: Color(0xFF11845D), fontWeight: FontWeight.w900)),
        if (car.showroomName.isNotEmpty)
          Card(child: ListTile(leading: const Icon(Icons.storefront_rounded), title: Text(car.showroomName), subtitle: Text(car.showroomVerified ? 'معرض موثّق' : 'معرض'), trailing: car.showroomVerified ? const Icon(Icons.verified_rounded, color: Color(0xFF11845D)) : null)),
        const SizedBox(height: 13),
        const Text('مواصفات السيارة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 9),
        Card(child: Padding(padding: const EdgeInsets.all(14), child: Wrap(spacing: 9, runSpacing: 9, children: specs.map((item) => SizedBox(width: (MediaQuery.sizeOf(context).width - 60) / 2, child: _Spec(label: item.$1, value: item.$2))).toList()))),
        if (car.description.isNotEmpty) ...[
          const SizedBox(height: 17),
          const Text('تفاصيل من البائع', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Card(child: Padding(padding: const EdgeInsets.all(15), child: Text(car.description, style: const TextStyle(height: 1.7)))),
        ],
        OutlinedButton.icon(onPressed: () => _addPriceAlert(context), icon: const Icon(Icons.notifications_active_outlined), label: const Text('أبلغني عند انخفاض السعر')) ,
        if (car.videoUrls.isNotEmpty) ...[const SizedBox(height: 12), OutlinedButton.icon(onPressed: () => launchUrl(Uri.parse(car.videoUrls.first), mode: LaunchMode.externalApplication), icon: const Icon(Icons.play_circle_outline), label: const Text('مشاهدة جولة الفيديو')),],
        if (car.acceptsTrade) ...[
          const SizedBox(height: 12),
          Card(color: Theme.of(context).colorScheme.secondaryContainer, child: ListTile(leading: const Icon(Icons.swap_horiz_rounded), title: const Text('يقبل المراوس'), subtitle: Text(car.tradeDetails.isEmpty ? 'تواصل مع البائع للتفاصيل.' : car.tradeDetails))),
        ],
        if (car.vin.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(child: ListTile(leading: const Icon(Icons.content_copy_rounded), title: const Text('رقم الشاصي'), subtitle: Text(_obscureVin(car.vin)), trailing: IconButton(onPressed: () async { await Clipboard.setData(ClipboardData(text: car.vin)); if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم نسخ رقم الشاصي'))); }, icon: const Icon(Icons.copy_all_rounded), tooltip: 'نسخ الشاصي'))),
        ],
        const SizedBox(height: 15),
        const Card(child: Padding(padding: EdgeInsets.all(14), child: Text('نصيحة أمان: افحص السيارة بنفسك وتأكد من مستنداتها ورقم الشاصي قبل دفع أي مبلغ. شارة التوثيق تعني مراجعة بيانات المعرض فقط، ولا تضمن الحالة الفنية للسيارة.', style: TextStyle(height: 1.65)))),
      ]),
    );
  }

  String _obscureVin(String value) => value.length < 6 ? value : '${value.substring(0, 4)}••••••${value.substring(value.length - 4)}';

  Future<void> _addPriceAlert(BuildContext context) async {
    final user = CarService.currentUser;
    if (user == null) { _message(context, 'سجّل الدخول لتفعيل تنبيه السعر.'); return; }
    try {
      final target = car.price == null ? null : car.price! * 0.95;
      await CarService.addPriceAlert(userId: user.id, carId: car.id, brand: car.brand, model: car.model, targetPrice: target, currency: car.currency);
      _message(context, 'سننبهك داخل التطبيق إذا انخفض السعر.');
    } catch (_) { _message(context, 'تعذر تفعيل التنبيه حالياً.'); }
  }
  Future<void> _favorite(BuildContext context) async {
    final user = CarService.currentUser;
    if (user == null) { _message(context, 'سجّل الدخول لحفظ السيارة في المفضلة.'); return; }
    try { await CarService.toggleFavorite(user.id, car.id); _message(context, 'تم تحديث المفضلة.'); }
    catch (_) { _message(context, 'تعذر حفظ السيارة حالياً.'); }
  }

  Future<void> _report(BuildContext context) async {
    if (CarService.currentUser == null) { _message(context, 'سجّل الدخول قبل إرسال البلاغ.'); return; }
    final reason = await showModalBottomSheet<String>(context: context, builder: (context) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [const Padding(padding: EdgeInsets.all(16), child: Text('سبب الإبلاغ', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18))), for (final item in ['السعر غير صحيح','السيارة مباعة أو غير متاحة','معلومات مضللة','إعلان مكرر','محتوى غير مناسب']) ListTile(title: Text(item), onTap: () => Navigator.pop(context, item))])));
    if (reason == null || !context.mounted) return;
    try { await CarService.submitReport(carId: car.id, reason: reason); _message(context, 'وصل البلاغ لفريق المراجعة. شكراً لمساعدتنا.'); }
    catch (_) { _message(context, 'تعذر إرسال البلاغ. حاول بعد تسجيل الدخول.'); }
  }

  void _message(BuildContext context, String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

class _Spec extends StatelessWidget {
  const _Spec({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: .45), borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)), const SizedBox(height: 4), Text(value.isEmpty ? 'غير محدد' : value, style: const TextStyle(fontWeight: FontWeight.w700))]));
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback();
  @override
  Widget build(BuildContext context) => Container(color: const Color(0xFFE5EBF2), child: const Center(child: Icon(Icons.directions_car_filled_rounded, color: Color(0xFF8295AA), size: 72)));
}

String _listingAge(DateTime date) {
  final days = DateTime.now().difference(date).inDays;
  if (days <= 0) return 'اليوم';
  if (days == 1) return 'منذ يوم';
  if (days < 7) return 'منذ $days أيام';
  if (days < 30) return 'منذ ${(days / 7).floor()} أسابيع';
  return 'منذ ${(days / 30).floor()} شهر';
}



