
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app_config.dart';

class CarService {
  CarService._();

  static final SupabaseClient client = Supabase.instance.client;

  static User? get currentUser => client.auth.currentUser;

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      anonKey: AppConfig.supabaseAnonKey,
    );
  }

  static String normalizeIraqiPhone(String phone) {
    var digits = phone.replaceAll(RegExp(r'[^0-9+]'), '');

    if (digits.startsWith('+')) {
      digits = digits.substring(1);
    }

    if (digits.startsWith('964')) {
      return '+$digits';
    }

    if (digits.startsWith('0')) {
      return '+964${digits.substring(1)}';
    }

    return '+964$digits';
  }

  static String whatsappNumber(String phone) {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');

    if (digits.startsWith('964')) {
      return digits;
    }

    if (digits.startsWith('0')) {
      return '964${digits.substring(1)}';
    }

    return '964$digits';
  }

  static Future<void> requestPhoneCode(String phone) async {
    await client.auth.signInWithOtp(
      phone: normalizeIraqiPhone(phone),
    );
  }

  static Future<User> verifyPhoneCode(
    String phone,
    String code,
  ) async {
    final response = await client.auth.verifyOTP(
      phone: normalizeIraqiPhone(phone),
      token: code.trim(),
      type: OtpType.sms,
    );

    final user = response.user;

    if (user == null) {
      throw const AuthException('تعذر إكمال تسجيل الدخول.');
    }

    return user;
  }

  static Future<Map<String, dynamic>?> loadProfile(String uid) {
    return client
        .from('profiles')
        .select()
        .eq('id', uid)
        .maybeSingle();
  }

  static Future<void> saveProfile({
    required String uid,
    required String fullName,
    required String phone,
    required String governorate,
    required String role,
    String district = '',
  }) async {
    await client.from('profiles').upsert({
      'id': uid,
      'full_name': fullName.trim(),
      'phone': normalizeIraqiPhone(phone),
      'governorate': governorate,
      'district': district.trim().isEmpty ? null : district.trim(),
      'account_type': role,
    });
  }

  static Future<bool> hasListings(String userId) async {
    final result = await client
        .from('cars')
        .select('id')
        .eq('seller_id', userId)
        .limit(1)
        .maybeSingle();

    return result != null;
  }

  static Future<List<Map<String, dynamic>>> fetchCars({
    String query = '',
    String governorate = '',
    String brand = '',
    String category = 'all',
  }) async {
    var request = client
        .from('cars')
        .select(
          '*, showrooms(name,is_verified), car_media(url,media_type,position)',
        )
        .inFilter('status', ['active', 'trial_active']);

    if (governorate.isNotEmpty) {
      request = request.eq('governorate', governorate);
    }

    if (brand.isNotEmpty) {
      request = request.eq('brand', brand);
    }

    if (category == 'trade') {
      request = request.eq('accepts_trade', true);
    }

    final rows = await request
        .order('is_featured', ascending: false)
        .order('created_at', ascending: false)
        .limit(120);

    final needle = query.trim().toLowerCase();

    return List<Map<String, dynamic>>.from(rows).where((row) {
      final condition = '${row['condition']} ${row['import_spec']}';

      if (category == 'zero' &&
          !RegExp(r'صفر|جديد|زيرو').hasMatch(condition)) {
        return false;
      }

      if (category == 'under10' &&
          (row['currency'] != 'USD' ||
              (num.tryParse('${row['price'] ?? ''}') ??
                      double.infinity) >=
                  10000)) {
        return false;
      }

      if (category == 'featured' && row['is_featured'] != true) {
        return false;
      }

      if (category == 'new') {
        final created = DateTime.tryParse('${row['created_at']}');

        if (created == null ||
            DateTime.now().difference(created).inDays > 7) {
          return false;
        }
      }

      if (needle.isEmpty) {
        return true;
      }

      return [
        row['brand'],
        row['model'],
        row['governorate'],
        row['district'],
        row['import_spec'],
      ].join(' ').toLowerCase().contains(needle);
    }).toList();
  }

  static Future<List<Map<String, dynamic>>> fetchShowrooms() async {
    final rows = await client
        .from('showrooms')
        .select()
        .eq('is_verified', true)
        .order('name');

    return List<Map<String, dynamic>>.from(rows);
  }

  static Future<String> _uploadCarFile({
    required String ownerId,
    required String carId,
    required XFile file,
    required String kind,
    int position = 0,
    bool plateMasked = false,
  }) async {
    final Uint8List bytes = await file.readAsBytes();

    final ext = file.name.contains('.')
        ? file.name.split('.').last.toLowerCase()
        : (kind == 'video' ? 'mp4' : 'jpg');

    final path =
        '$ownerId/$carId/${DateTime.now().microsecondsSinceEpoch}.$ext';

    await client.storage.from('car-media').uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(
        contentType: file.mimeType ??
            (kind == 'video' ? 'video/mp4' : 'image/jpeg'),
      ),
    );

    final url = client.storage.from('car-media').getPublicUrl(path);

    await client.from('car_media').insert({
      'car_id': carId,
      'url': url,
      'media_type': kind,
      'position': position,
      'plate_masked': plateMasked,
    });

    return url;
  }

  static Future<String> createCar({
    required String sellerId,
    required Map<String, dynamic> values,
    required List<XFile> photos,
    required List<XFile> accidentPhotos,
    XFile? video,
    bool maskPlates = false,
  }) async {
    final profile = await loadProfile(sellerId);

    if (profile == null) {
      throw const AuthException(
        'أكمل ملفك الشخصي قبل نشر السيارة.',
      );
    }

    final created = await client.from('cars').insert({
      ...values,
      'seller_id': sellerId,
      'seller_name': profile['full_name'],
      'seller_phone': profile['phone'],
      'status': 'trial_active',
      'is_featured': false,
    }).select('id').single();

    final carId = '${created['id']}';

    for (var i = 0; i < photos.length; i++) {
      await _uploadCarFile(
        ownerId: sellerId,
        carId: carId,
        file: photos[i],
        kind: 'normal',
        position: i,
        plateMasked: maskPlates,
      );
    }

    for (var i = 0; i < accidentPhotos.length; i++) {
      await _uploadCarFile(
        ownerId: sellerId,
        carId: carId,
        file: accidentPhotos[i],
        kind: 'accident',
        position: i,
      );
    }

    if (video != null) {
      await _uploadCarFile(
        ownerId: sellerId,
        carId: carId,
        file: video,
        kind: 'video',
      );
    }

    return carId;
  }

  static Future<List<Map<String, dynamic>>> myCars(
    String userId,
  ) async {
    final rows = await client
        .from('cars')
        .select('*,car_media(url,media_type,position)')
        .eq('seller_id', userId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows);
  }

  static Future<List<Map<String, dynamic>>> myFavorites(
    String userId,
  ) async {
    final rows = await client
        .from('favorites')
        .select(
          'car_id,cars(*,showrooms(name,is_verified),car_media(url,media_type,position))',
        )
        .eq('user_id', userId);

    return List<Map<String, dynamic>>.from(rows);
  }

  static Future<void> toggleFavorite(
    String userId,
    String carId,
  ) async {
    final row = await client
        .from('favorites')
        .select('id')
        .eq('user_id', userId)
        .eq('car_id', carId)
        .maybeSingle();

    if (row == null) {
      await client.from('favorites').insert({
        'user_id': userId,
        'car_id': carId,
      });
    } else {
      await client
          .from('favorites')
          .delete()
          .eq('id', row['id']);
    }
  }

  static Future<void> markSold(String carId) async {
    await client
        .from('cars')
        .update({'status': 'sold'})
        .eq('id', carId);
  }

  static Future<void> requestCar({
    required String userId,
    required String brand,
    required String model,
    required int? yearFrom,
    required int? yearTo,
    required num? budget,
    required String currency,
    required String governorate,
    required String details,
  }) async {
    await client.from('car_requests').insert({
      'requester_id': userId,
      'brand': brand,
      'model': model,
      'year_from': yearFrom,
      'year_to': yearTo,
      'budget_max': budget,
      'currency': currency,
      'governorate': governorate,
      'details': details.trim(),
    });
  }

  static Future<void> addPriceAlert({
    required String userId,
    required String carId,
    required String brand,
    required String model,
    required num? targetPrice,
    required String currency,
  }) async {
    await client.from('price_alerts').insert({
      'user_id': userId,
      'car_id': carId,
      'brand': brand,
      'model': model,
      'target_price': targetPrice,
      'currency': currency,
      'status': 'active',
    });
  }

  static Future<void> submitReport({
    required String carId,
    required String reason,
    String details = '',
  }) async {
    await client.from('reports').insert({
      'car_id': carId,
      'reporter_id': currentUser?.id,
      'reason': reason,
      'details': details.trim(),
      'status': 'open',
    });
  }

  static Future<void> submitPayment({
    required String userId,
    required String? carId,
    required String method,
    required XFile receipt,
    String transactionRef = '',
    int? amountIqd,
    String paymentType = 'listing',
    String? showroomId,
  }) async {
    final ext = receipt.name.contains('.')
        ? receipt.name.split('.').last.toLowerCase()
        : 'jpg';

    final path =
        '$userId/${DateTime.now().microsecondsSinceEpoch}.$ext';

    await client.storage.from('payment-receipts').uploadBinary(
      path,
      await receipt.readAsBytes(),
      fileOptions: FileOptions(
        contentType: receipt.mimeType ?? 'image/jpeg',
      ),
    );

    await client.from('payments').insert({
      'user_id': userId,
      'car_id': carId,
      'showroom_id': showroomId,
      'payment_type': paymentType,
      'method': method,
      'amount_iqd': amountIqd ??
          (paymentType == 'repost' ? 5000 : 10000),
      'receipt_image_url': path,
      'transaction_ref': transactionRef.trim(),
      'status': 'pending',
    });
  }
}
