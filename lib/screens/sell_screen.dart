import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/iraq_catalog.dart';
import '../services/car_service.dart';

class SellScreen extends StatefulWidget {
  const SellScreen({super.key, required this.profile});
  final Map<String, dynamic> profile;
  @override
  State<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends State<SellScreen> {
  final _formKey = GlobalKey<FormState>();
  final _model = TextEditingController();
  final _price = TextEditingController();
  final _mileage = TextEditingController();
  final _vin = TextEditingController();
  final _description = TextEditingController();
  final _tradeDetails = TextEditingController();
  final _transactionRef = TextEditingController();
  final _picker = ImagePicker();
  int _step = 0;
  String _brand = IraqCatalog.brands.first;
  String _year = DateTime.now().year.toString();
  String _governorate = IraqCatalog.governorates.first;
  String _plate = IraqCatalog.plateTypes.first;
  String _import = IraqCatalog.importSpecs.first;
  String _condition = IraqCatalog.conditions[1];
  String _fuel = IraqCatalog.fuelTypes.first;
  String _transmission = IraqCatalog.transmissions.first;
  String _currency = 'USD';
  String _method = 'zaincash';
  String _mileageUnit = 'كم';
  bool _negotiable = true;
  bool _trade = false;
  bool _maskPlate = true;
  bool _hasExistingListing = false;
  bool _checkingHistory = true;
  bool _saving = false;
  String? _error;
  List<XFile> _photos = [];
  List<XFile> _accidentPhotos = [];
  XFile? _video;
  XFile? _receipt;

  @override
  void initState() {
    super.initState();
    _checkHistory();
    _governorate = '${widget.profile['governorate'] ?? IraqCatalog.governorates.first}';
  }

  @override
  void dispose() {
    _model.dispose(); _price.dispose(); _mileage.dispose(); _vin.dispose();
    _description.dispose(); _tradeDetails.dispose(); _transactionRef.dispose();
    super.dispose();
  }

  Future<void> _checkHistory() async {
    try {
      final hasListings = await CarService.hasListings('${widget.profile['id']}');
      if (mounted) setState(() { _hasExistingListing = hasListings; _checkingHistory = false; });
    } catch (_) { if (mounted) setState(() => _checkingHistory = false); }
  }

  void _next() {
    if (_step == 0 && (_model.text.trim().isEmpty || _governorate.isEmpty)) {
      setState(() => _error = 'اختر الشركة والمحافظة واكتب الموديل.'); return;
    }
    if (_step == 2) {
      final number = num.tryParse(_price.text.replaceAll(',', '').trim());
      if (number == null || number <= 0) { setState(() => _error = 'أدخل سعراً صحيحاً أو عدّل الإعلان ليكون السعر عند الاتصال.'); return; }
    }
    if (_step < 3) { setState(() { _step++; _error = null; }); }
  }

  void _back() {
    if (_step > 0) setState(() { _step--; _error = null; }); else Navigator.pop(context);
  }

  Future<void> _pickPhotos({required bool accident}) async {
    try {
      final files = await _picker.pickMultiImage(imageQuality: 82, maxWidth: 1920);
      if (!mounted || files.isEmpty) return;
      setState(() {
        if (accident) { _accidentPhotos = [..._accidentPhotos, ...files].take(12).toList(); }
        else { _photos = [..._photos, ...files].take(12).toList(); }
      });
    } catch (_) { if (mounted) setState(() => _error = 'تعذر فتح معرض الصور.'); }
  }

  Future<void> _pickVideo() async {
    try {
      final file = await _picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(seconds: 30));
      if (mounted && file != null) setState(() => _video = file);
    } catch (_) { if (mounted) setState(() => _error = 'تعذر اختيار الفيديو.'); }
  }

  Future<void> _pickReceipt() async {
    final file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 82, maxWidth: 1600);
    if (mounted && file != null) setState(() => _receipt = file);
  }

  Future<XFile> _applySticker(XFile file) async {
    final bytes = await file.readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 1800);
    final frame = await codec.getNextFrame();
    final source = frame.image;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final width = source.width.toDouble();
    final height = source.height.toDouble();
    canvas.drawImage(source, Offset.zero, Paint());
    final sticker = Rect.fromLTWH(width * .34, height * .805, width * .32, height * .085);
    canvas.drawRRect(RRect.fromRectAndRadius(sticker, Radius.circular(width * .012)), Paint()..color = const Color(0xFF102B55));
    final painter = TextPainter(
      text: TextSpan(text: 'معارض العراق', style: TextStyle(fontFamily: 'Tajawal', color: Colors.white, fontSize: width * .027, fontWeight: FontWeight.w800)),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
    )..layout(maxWidth: sticker.width - width * .02);
    painter.paint(canvas, Offset(sticker.center.dx - painter.width / 2, sticker.center.dy - painter.height / 2));
    final picture = recorder.endRecording();
    final image = await picture.toImage(source.width, source.height);
    final result = await image.toByteData(format: ui.ImageByteFormat.png);
    source.dispose(); image.dispose(); picture.dispose(); codec.dispose();
    if (result == null) throw Exception('تعذر معالجة الصورة');
    return XFile.fromData(result.buffer.asUint8List(result.offsetInBytes, result.lengthInBytes), name: 'iraq_car_${DateTime.now().microsecondsSinceEpoch}.png', mimeType: 'image/png');
  }

  Future<void> _publish() async {
    if (_photos.length < 3) { setState(() => _error = 'أضف 3 صور واضحة على الأقل للواجهة والجوانب والداخل.'); return; }
    if (_hasExistingListing && _receipt == null) { setState(() => _error = 'أرفق إيصال الدفع حتى يظهر إعلانك بعد مراجعة الإدارة.'); return; }
    if (_checkingHistory) { setState(() => _error = 'انتظر قليلاً حتى نتحقق من أهلية التجربة المجانية.'); return; }
    setState(() { _saving = true; _error = null; });
    try {
      final user = CarService.currentUser;
      if (user == null) throw const AuthException('انتهت جلسة الدخول. سجل الدخول مجدداً.');
      final mileage = int.tryParse(_mileage.text.replaceAll(',', '').trim());
      final photoFiles = <XFile>[];
      for (final file in _photos) { photoFiles.add(_maskPlate ? await _applySticker(file) : file); }
      final carId = await CarService.createCar(
        sellerId: user.id,
        values: {
          'brand': _brand,
          'model': _model.text.trim(),
          'year': int.parse(_year),
          'governorate': _governorate,
          'district': widget.profile['district'],
          'plate_type': _plate,
          'import_spec': _import,
          'condition': _condition,
          'mileage': mileage,
          'mileage_unit': _mileageUnit,
          'fuel_type': _fuel,
          'transmission': _transmission,
          'price': num.parse(_price.text.replaceAll(',', '').trim()),
          'currency': _currency,
          'negotiable': _negotiable,
          'accepts_trade': _trade,
          'trade_details': _trade ? _tradeDetails.text.trim() : null,
          'vin': _vin.text.trim().isEmpty ? null : _vin.text.trim().toUpperCase(),
          'description': _description.text.trim(),
          'showroom_id': widget.profile['account_type'] == 'showroom' ? await _showroomId(user.id) : null,
        },
        photos: photoFiles,
        accidentPhotos: _accidentPhotos,
        video: _video,
        maskPlates: _maskPlate,
      );
      if (_hasExistingListing && _receipt != null) {
        await CarService.submitPayment(userId: user.id, carId: carId, method: _method, receipt: _receipt!, transactionRef: _transactionRef.text, amountIqd: 10000);
      }
      if (!mounted) return;
      await showDialog<void>(context: context, builder: (context) => AlertDialog(
        icon: Icon(_hasExistingListing ? Icons.hourglass_top_rounded : Icons.celebration_rounded, color: const Color(0xFF11845D), size: 42),
        title: Text(_hasExistingListing ? 'الإعلان بانتظار مراجعة الإيصال' : 'إعلانك صار بالسوق!'),
        content: Text(_hasExistingListing ? 'بعد الموافقة على إيصال الدفع، سيظهر إعلانك لمدة 30 يوماً.' : 'بدأت تجربتك المجانية لمدة 7 أيام. نذكّرك قبل انتهاء المدة.'),
        actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('تمام'))],
      ));
      if (mounted) Navigator.pop(context, carId);
    } catch (e) {
      if (mounted) setState(() => _error = 'تعذر نشر السيارة. ${e is PostgrestException ? e.message : e.toString()}');
    } finally { if (mounted) setState(() => _saving = false); }
  }

  Future<String?> _showroomId(String userId) async {
    final result = await CarService.client.from('showrooms').select('id').eq('owner_id', userId).maybeSingle();
    return result?['id'] as String?;
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['بيانات السيارة','الحالة والمواصفات','السعر والتفاصيل','الصور والنشر'];
    return Scaffold(
      appBar: AppBar(title: const Text('إضافة سيارة'), leading: IconButton(onPressed: _back, icon: const Icon(Icons.arrow_back))),
      body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(18, 8, 18, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Text('الخطوة ${_step + 1} من 4', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w800))), Text(titles[_step], style: const TextStyle(fontWeight: FontWeight.w700))]),
          const SizedBox(height: 9),
          ClipRRect(borderRadius: BorderRadius.circular(9), child: LinearProgressIndicator(value: (_step + 1) / 4, minHeight: 7, color: const Color(0xFF11845D), backgroundColor: const Color(0xFFE3EAF1))),
          const SizedBox(height: 4),
          const Text('خطوات قصيرة، وتقدر ترجع بين الخطوات لتعديل البيانات.', style: TextStyle(fontSize: 12, color: Colors.grey)),
        ])),
        Expanded(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(18, 5, 18, 20), child: Form(key: _formKey, child: _stepBody(context)))),
        if (_error != null) Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: Text(_error!, style: const TextStyle(color: Colors.red))),
        SafeArea(top: false, child: Padding(padding: const EdgeInsets.all(15), child: Row(children: [
          if (_step > 0) OutlinedButton(onPressed: _saving ? null : _back, child: const Text('السابق')),
          const SizedBox(width: 9),
          Expanded(child: FilledButton.icon(onPressed: _saving ? null : _step == 3 ? _publish : _next, icon: _saving ? const SizedBox(width: 18,height: 18,child: CircularProgressIndicator(strokeWidth: 2,color: Colors.white)) : Icon(_step == 3 ? Icons.publish_rounded : Icons.arrow_forward_rounded), label: Text(_saving ? 'جاري النشر…' : _step == 3 ? (_hasExistingListing ? 'إرسال للمراجعة' : 'نشر مجاناً 7 أيام') : 'التالي'), style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50), backgroundColor: const Color(0xFF11845D), foregroundColor: Colors.white))),
        ]))),
      ]))),
    );
  }

  Widget _stepBody(BuildContext context) {
    switch (_step) {
      case 0:
        return Column(children: [
          _drop('الشركة', _brand, IraqCatalog.brands, (v) => setState(() => _brand = v)),
          const SizedBox(height: 11),
          TextFormField(controller: _model, decoration: const InputDecoration(labelText: 'الموديل والفئة، مثال: كامري LE', prefixIcon: Icon(Icons.directions_car_outlined))),
          const SizedBox(height: 11),
          _drop('سنة الصنع', _year, List.generate(DateTime.now().year - 1989, (i) => '${DateTime.now().year - i}'), (v) => setState(() => _year = v)),
          const SizedBox(height: 11),
          _drop('المحافظة', _governorate, IraqCatalog.governorates, (v) => setState(() => _governorate = v)),
          const SizedBox(height: 11),
          _drop('نوع اللوحة / الترقيم', _plate, IraqCatalog.plateTypes, (v) => setState(() => _plate = v)),
        ]);
      case 1:
        return Column(children: [
          _drop('الوارد / المواصفات', _import, IraqCatalog.importSpecs, (v) => setState(() => _import = v)),
          const SizedBox(height: 11),
          _drop('الحالة الفنية', _condition, IraqCatalog.conditions, (v) => setState(() => _condition = v)),
          const SizedBox(height: 11),
          Row(children: [Expanded(child: TextFormField(controller: _mileage, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'قراءة العداد'))), const SizedBox(width: 9), Expanded(child: _drop('وحدة العداد', _mileageUnit, const ['كم','ميل'], (v) => setState(() => _mileageUnit = v)))]),
          const SizedBox(height: 11),
          Row(children: [Expanded(child: _drop('الوقود', _fuel, IraqCatalog.fuelTypes, (v) => setState(() => _fuel = v))), const SizedBox(width: 9), Expanded(child: _drop('ناقل الحركة', _transmission, IraqCatalog.transmissions, (v) => setState(() => _transmission = v)))]),
          const SizedBox(height: 11),
          TextFormField(controller: _vin, textCapitalization: TextCapitalization.characters, maxLength: 17, decoration: const InputDecoration(labelText: 'رقم الشاصي VIN (اختياري)', prefixIcon: Icon(Icons.content_copy_outlined)), onChanged: (_) => setState(() {})),
          if (_vin.text.isNotEmpty) Align(alignment: AlignmentDirectional.centerEnd, child: TextButton.icon(onPressed: () { Clipboard.setData(ClipboardData(text: _vin.text.trim().toUpperCase())); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم نسخ رقم الشاصي'))); }, icon: const Icon(Icons.copy, size: 17), label: const Text('نسخ الشاصي'))),
        ]);
      case 2:
        return Column(children: [
          Row(children: [Expanded(flex: 2, child: TextFormField(controller: _price, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'السعر المطلوب'))), const SizedBox(width: 9), Expanded(child: _drop('العملة', _currency, const ['USD','IQD'], (v) => setState(() => _currency = v))) ]),
          const SizedBox(height: 11),
          SwitchListTile(value: _negotiable, onChanged: (v) => setState(() => _negotiable = v), title: const Text('السعر قابل للتفاوض'), contentPadding: EdgeInsets.zero),
          SwitchListTile(value: _trade, onChanged: (v) => setState(() => _trade = v), title: const Text('أقبل المراوس'), contentPadding: EdgeInsets.zero),
          if (_trade) ...[const SizedBox(height: 8), TextFormField(controller: _tradeDetails, decoration: const InputDecoration(labelText: 'ما السيارة التي تقبل مبادلتها؟'))],
          const SizedBox(height: 11),
          TextFormField(controller: _description, maxLines: 4, maxLength: 600, decoration: const InputDecoration(labelText: 'تفاصيل إضافية (اختياري)', alignLabelWithHint: true)),
          Container(margin: const EdgeInsets.only(top: 8), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFEAF5EF), borderRadius: BorderRadius.circular(12)), child: const Row(children: [Icon(Icons.tips_and_updates_outlined, color: Color(0xFF11845D)), SizedBox(width: 9), Expanded(child: Text('السعر الواضح والمعلومات الدقيقة تجذب مشترين جادين وتختصر وقتك.', style: TextStyle(height: 1.5)))])),
        ]);
      default:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SwitchListTile(value: _maskPlate, onChanged: (v) => setState(() => _maskPlate = v), title: const Text('تغطية اللوحة بملصق التطبيق'), subtitle: const Text('ضع الملصق في منتصف أسفل الصورة. راجع المعاينة قبل النشر.'), contentPadding: EdgeInsets.zero),
          _mediaPicker(title: 'صور السيارة (3 على الأقل)', count: _photos.length, onPressed: () => _pickPhotos(accident: false), files: _photos, onRemove: (i) => setState(() => _photos.removeAt(i)), mask: _maskPlate),
          const SizedBox(height: 12),
          _mediaPicker(title: 'صور الحادث / تقرير السونار (اختياري)', count: _accidentPhotos.length, onPressed: () => _pickPhotos(accident: true), files: _accidentPhotos, onRemove: (i) => setState(() => _accidentPhotos.removeAt(i)), mask: false),
          const SizedBox(height: 11),
          OutlinedButton.icon(onPressed: _pickVideo, icon: const Icon(Icons.video_camera_back_outlined), label: Text(_video == null ? 'أضف جولة فيديو قصيرة (15–30 ثانية)' : 'تم اختيار فيديو الجولة')),
          const SizedBox(height: 14),
          Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('خطة النشر', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 7),
            Text(_hasExistingListing ? 'نشر لمدة 30 يوماً — 10,000 د.ع. سيبقى الإعلان بانتظار مراجعة الإيصال.' : 'تجربة مجانية لأول إعلان لمدة 7 أيام. بعدها يتوقف الإعلان إلى حين الدفع.'),
            if (_hasExistingListing) ...[
              const SizedBox(height: 12),
              SegmentedButton<String>(segments: const [ButtonSegment(value: 'zaincash', label: Text('زين كاش')), ButtonSegment(value: 'rafidain', label: Text('الرافدين'))], selected: {_method}, onSelectionChanged: (v) => setState(() => _method = v.first)),
              const SizedBox(height: 9),
              OutlinedButton.icon(onPressed: _pickReceipt, icon: Icon(_receipt == null ? Icons.upload_file : Icons.check_circle_outline), label: Text(_receipt == null ? 'إرفاق إيصال التحويل' : 'الإيصال جاهز للمراجعة')),
              TextField(controller: _transactionRef, decoration: const InputDecoration(labelText: 'رقم العملية (اختياري)')),
            ] else if (_checkingHistory)
              const Padding(padding: EdgeInsets.all(10), child: LinearProgressIndicator()),
          ]))),
          const SizedBox(height: 10),
          const Text('تظهر تفاصيل حالتك للزائر بشفافية. لا تضع معلومات شخصية أو أرقاماً سرية في وصف الإعلان.', style: TextStyle(color: Colors.grey, fontSize: 12, height: 1.6)),
        ]);
    }
  }

  Widget _drop(String label, String value, List<String> items, ValueChanged<String> onChanged) => DropdownButtonFormField<String>(
    value: items.contains(value) ? value : items.first,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: items.map((item) => DropdownMenuItem(value: item, child: Text(item, overflow: TextOverflow.ellipsis))).toList(),
    onChanged: (v) { if (v != null) onChanged(v); },
  );

  Widget _mediaPicker({required String title, required int count, required VoidCallback onPressed, required List<XFile> files, required ValueChanged<int> onRemove, required bool mask}) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800))), Text('$count')]),
    const SizedBox(height: 8),
    SizedBox(height: 104, child: ListView(scrollDirection: Axis.horizontal, children: [
      ...files.asMap().entries.map((entry) => Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: Stack(children: [
        ClipRRect(borderRadius: BorderRadius.circular(12), child: FutureBuilder<Uint8List>(future: entry.value.readAsBytes(), builder: (context,snapshot) => snapshot.hasData ? Image.memory(snapshot.data!, width: 122, height: 104, fit: BoxFit.cover) : Container(width: 122, height: 104, color: const Color(0xFFE5EAF0), child: const Center(child: CircularProgressIndicator(strokeWidth: 2))))),
        if (mask) const Positioned(bottom: 15,left: 19,right: 19,child: DecoratedBox(decoration: BoxDecoration(color: Color(0xFF102B55),borderRadius: BorderRadius.all(Radius.circular(5))),child: Padding(padding: EdgeInsets.symmetric(vertical: 3),child: Text('معارض العراق',textAlign: TextAlign.center,style: TextStyle(color: Colors.white,fontSize: 9,fontWeight: FontWeight.w800))))),
        Positioned(top: 3,left: 3,child: InkWell(onTap: () => onRemove(entry.key), child: const CircleAvatar(radius: 12,backgroundColor: Colors.white,child: Icon(Icons.close,size: 15,color: Colors.red)))),
      ]))),
      InkWell(onTap: onPressed, borderRadius: BorderRadius.circular(12), child: Container(width: 122,height: 104,decoration: BoxDecoration(borderRadius: BorderRadius.circular(12),border: Border.all(color: const Color(0xFFCED8E2))),child: const Column(mainAxisAlignment: MainAxisAlignment.center,children: [Icon(Icons.add_a_photo_outlined),SizedBox(height: 5),Text('اختر صوراً',style: TextStyle(fontSize: 12))]))),
    ])),
  ]);
}

