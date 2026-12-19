import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/car_listing.dart';
import '../services/car_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.profile, required this.onSignIn, required this.onChanged});
  final Map<String, dynamic>? profile;
  final VoidCallback onSignIn;
  final VoidCallback onChanged;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  List<Map<String, dynamic>> _cars = [];
  List<CarListing> _favorites = [];
  bool _loading = false;
  String? _error;

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.profile?['id'] != oldWidget.profile?['id']) _load();
  }

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final id = widget.profile?['id'];
    if (id == null) { if (mounted) setState(() { _cars = []; _favorites = []; }); return; }
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait([CarService.myCars('$id'), CarService.myFavorites('$id')]);
      final favRows = results[1] as List<Map<String, dynamic>>;
      if (!mounted) return;
      setState(() {
        _cars = results[0] as List<Map<String, dynamic>>;
        _favorites = favRows.where((row) => row['cars'] is Map<String,dynamic>).map((row) => CarListing.fromMap(row['cars'] as Map<String,dynamic>)).toList();
        _loading = false;
      });
    } catch (e) { if (mounted) setState(() { _error = 'تعذر تحميل الحساب. ${e.toString()}'; _loading = false; }); }
  }

  Future<void> _showNotifications() async {
    final userId = '${widget.profile?['id'] ?? ''}';
    if (userId.isEmpty) return;
    try {
      final rows = await CarService.client.from('notifications').select().eq('user_id', userId).order('created_at', ascending: false).limit(50);
      if (!mounted) return;
      await showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (sheetContext) => SafeArea(child: SizedBox(height: MediaQuery.sizeOf(sheetContext).height * .7, child: Column(children: [const Padding(padding: EdgeInsets.all(18), child: Text('إشعاراتك', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800))), Expanded(child: rows.isEmpty ? const Center(child: Text('لا توجد إشعارات جديدة حالياً.')) : ListView.builder(itemCount: rows.length, itemBuilder: (context, index) { final row = rows[index]; return ListTile(leading: const CircleAvatar(child: Icon(Icons.notifications_active_outlined)), title: Text('${row['title'] ?? 'إشعار'}'), subtitle: Text('${row['body'] ?? ''}'), onTap: () async { if (row['read_at'] == null) await CarService.client.from('notifications').update({'read_at': DateTime.now().toUtc().toIso8601String()}).eq('id', row['id']); if (sheetContext.mounted) Navigator.pop(sheetContext); }); }))]))));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر تحميل الإشعارات.')));
    }
  }
  Future<void> _signOut() async {
    await CarService.client.auth.signOut();
    widget.onChanged();
    if (mounted) setState(() { _cars = []; _favorites = []; });
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    if (profile == null) return Scaffold(appBar: AppBar(title: const Text('حسابي')), body: Center(child: Padding(padding: const EdgeInsets.all(25), child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.person_outline, size: 64, color: Color(0xFF102B55)), const SizedBox(height: 14), const Text('تابع سياراتك ومفضلاتك من مكان واحد', textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)), const SizedBox(height: 9), const Text('التصفح لا يحتاج حساباً. سجّل الدخول عند الحفظ أو النشر.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)), const SizedBox(height: 17), FilledButton.icon(onPressed: widget.onSignIn, icon: const Icon(Icons.login), label: const Text('دخول / إنشاء حساب'))]))));
    final referral = '${profile['referral_code'] ?? 'IRAQZNZ'}';
    final showroom = profile['account_type'] == 'showroom';
    return Scaffold(
      appBar: AppBar(title: const Text('حسابي'), actions: [IconButton(tooltip: 'الإشعارات', onPressed: _showNotifications, icon: const Icon(Icons.notifications_outlined)), IconButton(tooltip: 'تسجيل الخروج', onPressed: _signOut, icon: const Icon(Icons.logout))]),
      body: RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 35), children: [
        Card(child: Padding(padding: const EdgeInsets.all(17), child: Row(children: [
          CircleAvatar(radius: 27, backgroundColor: const Color(0xFF102B55), child: Icon(showroom ? Icons.storefront : Icons.person, color: Colors.white)),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${profile['full_name'] ?? 'مستخدم'}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)), const SizedBox(height: 3), Text('${profile['governorate'] ?? ''} · ${profile['phone'] ?? ''}', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 13)), if (showroom) const Text('صاحب معرض', style: TextStyle(color: Color(0xFF11845D), fontWeight: FontWeight.w700))])),
        ]))),
        const SizedBox(height: 13),
        Row(children: [
          Expanded(child: _Metric(label: 'إعلاناتي', value: '${_cars.length}', icon: Icons.directions_car_outlined)),
          const SizedBox(width: 9),
          Expanded(child: _Metric(label: 'المفضلة', value: '${_favorites.length}', icon: Icons.favorite_border)),
          const SizedBox(width: 9),
          Expanded(child: _Metric(label: 'نشطة', value: '${_cars.where((c) => c['status']=='active'||c['status']=='trial_active').length}', icon: Icons.check_circle_outline)),
        ]),
        const SizedBox(height: 15),
        Card(child: ListTile(leading: const Icon(Icons.card_giftcard_rounded, color: Color(0xFF11845D)), title: const Text('ادعُ صديقاً وخذ رصيد تمديد'), subtitle: Text('كود الدعوة: $referral'), trailing: IconButton(onPressed: () async { await Clipboard.setData(ClipboardData(text: referral)); if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم نسخ كود الدعوة'))); }, icon: const Icon(Icons.copy_outlined)))),
        const SizedBox(height: 20),
        Row(children: [const Expanded(child: Text('إعلاناتي', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800))), IconButton(onPressed: _load, icon: const Icon(Icons.refresh))]),
        if (_loading) const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()))
        else if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red))
        else if (_cars.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(18), child: Text('ما عندك إعلانات بعد. أضف سيارتك وابدأ أول إعلان مجاناً لمدة أسبوع.')))
        else ..._cars.map((car) => _ManagedCar(car: car, onChanged: _load)),
        const SizedBox(height: 20),
        Row(children: [const Expanded(child: Text('المفضلة', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800))), IconButton(onPressed: _load, icon: const Icon(Icons.refresh))]),
        if (_favorites.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(18), child: Text('اضغط القلب على أي سيارة حتى تحفظها هنا.')))
        else ..._favorites.map((car) => Card(margin: const EdgeInsets.only(bottom: 9), child: ListTile(leading: car.images.isEmpty ? const Icon(Icons.directions_car) : ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(car.images.first, width: 55, height: 48, fit: BoxFit.cover)), title: Text('${car.brand} ${car.model} ${car.year}'), subtitle: Text(car.formattedPrice), trailing: IconButton(onPressed: () async { await CarService.toggleFavorite('${profile['id']}', car.id); _load(); }, icon: const Icon(Icons.favorite, color: Colors.redAccent))))),
      ])),
    );
  }
}

class _ManagedCar extends StatefulWidget {
  const _ManagedCar({required this.car, required this.onChanged});
  final Map<String, dynamic> car;
  final VoidCallback onChanged;
  @override
  State<_ManagedCar> createState() => _ManagedCarState();
}

class _ManagedCarState extends State<_ManagedCar> {
  final _picker = ImagePicker();
  bool _busy = false;

  String get _status => switch ('${widget.car['status']}') {
    'active' => 'منشور ومدفوع', 'trial_active' => 'تجربة مجانية', 'pending_payment' => 'بانتظار الدفع', 'expired' => 'انتهى النشر', 'sold' => 'تم البيع', 'hidden' => 'مخفي', _ => 'قيد المراجعة'
  };

  Color get _statusColor => '${widget.car['status']}' == 'active' || '${widget.car['status']}' == 'trial_active' ? const Color(0xFF11845D) : Colors.orange.shade800;

  Future<void> _markSold() async {
    setState(() => _busy = true);
    try { await CarService.client.from('cars').update({'status':'sold'}).eq('id', widget.car['id']); widget.onChanged(); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر تحديث الإعلان: $e'))); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _renew() async {
    final receipt = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (receipt == null || !mounted) return;
    final method = await showModalBottomSheet<String>(context: context, builder: (context) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [const Padding(padding: EdgeInsets.all(16), child: Text('إعادة النشر: 5,000 د.ع لمدة 30 يوماً', style: TextStyle(fontWeight: FontWeight.w800))), ListTile(title: const Text('زين كاش'), onTap: () => Navigator.pop(context,'zaincash')), ListTile(title: const Text('الرافدين — MasterCard / Visa'), onTap: () => Navigator.pop(context,'rafidain'))])));
    if (method == null) return;
    setState(() => _busy = true);
    try { await CarService.submitPayment(userId: CarService.currentUser!.id, carId: '${widget.car['id']}', method: method, receipt: receipt, amountIqd: 5000, paymentType: 'repost'); widget.onChanged(); if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال الإيصال للمراجعة.'))); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر إرسال الإيصال: $e'))); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.car['car_media'] as List? ?? const [];
    final imageUrl = images.isNotEmpty && images.first is Map ? '${images.first['url']}' : '';
    return Card(margin: const EdgeInsets.only(bottom: 10), child: Column(children: [
      ListTile(leading: imageUrl.isEmpty ? const Icon(Icons.directions_car_filled) : ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(imageUrl, width: 55, height: 48, fit: BoxFit.cover)), title: Text('${widget.car['brand']} ${widget.car['model']} ${widget.car['year']}', maxLines: 1, overflow: TextOverflow.ellipsis), subtitle: Text('${widget.car['price'] ?? '—'} ${widget.car['currency'] ?? ''} · $_status', style: TextStyle(color: _statusColor)), trailing: IconButton(onPressed: () => SharePlus.instance.share(ShareParams(text: '${widget.car['brand']} ${widget.car['model']} للبيع في العراق')), icon: const Icon(Icons.share_outlined))),
      if ('${widget.car['status']}' != 'sold') Padding(padding: const EdgeInsets.fromLTRB(12,0,12,12), child: Row(children: [
        if ('${widget.car['status']}' == 'expired' || '${widget.car['status']}' == 'pending_payment') Expanded(child: OutlinedButton.icon(onPressed: _busy ? null : _renew, icon: const Icon(Icons.refresh), label: const Text('إعادة النشر'))),
        if ('${widget.car['status']}' == 'expired' || '${widget.car['status']}' == 'pending_payment') const SizedBox(width: 8),
        Expanded(child: OutlinedButton.icon(onPressed: _busy ? null : _markSold, icon: const Icon(Icons.check_circle_outline), label: const Text('تم البيع'))),
      ])),
    ]));
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, required this.icon});
  final String label; final String value; final IconData icon;
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [Icon(icon, color: const Color(0xFF11845D)), const SizedBox(height: 4), Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)), Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey))])));
}

