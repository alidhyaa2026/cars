import 'package:flutter/foundation.dart';

@immutable
class CarListing {
  const CarListing({
    required this.id,
    required this.sellerId,
    required this.brand,
    required this.model,
    required this.year,
    required this.price,
    required this.currency,
    required this.governorate,
    required this.createdAt,
    this.district = '',
    this.plateType = '',
    this.importSpec = '',
    this.condition = '',
    this.mileage = 0,
    this.mileageUnit = 'كم',
    this.fuelType = '',
    this.transmission = '',
    this.vin = '',
    this.description = '',
    this.sellerName = '',
    this.sellerPhone = '',
    this.showroomName = '',
    this.showroomVerified = false,
    this.acceptsTrade = false,
    this.tradeDetails = '',
    this.isFeatured = false,
    this.status = 'active',
    this.images = const [],
    this.videoUrls = const [],
  });

  final String id;
  final String sellerId;
  final String brand;
  final String model;
  final int year;
  final num? price;
  final String currency;
  final String governorate;
  final String district;
  final String plateType;
  final String importSpec;
  final String condition;
  final int mileage;
  final String mileageUnit;
  final String fuelType;
  final String transmission;
  final String vin;
  final String description;
  final String sellerName;
  final String sellerPhone;
  final String showroomName;
  final bool showroomVerified;
  final bool acceptsTrade;
  final String tradeDetails;
  final bool isFeatured;
  final String status;
  final DateTime createdAt;
  final List<String> images;
  final List<String> videoUrls;

  factory CarListing.fromMap(Map<String, dynamic> map) {
    final showroom = map['showrooms'] is Map<String, dynamic>
        ? map['showrooms'] as Map<String, dynamic>
        : <String, dynamic>{};
    final media = map['car_media'] is List ? map['car_media'] as List : const [];
    List<String> readMedia(String type) => media
        .whereType<Map<String, dynamic>>()
        .where((item) => item['media_type'] == type)
        .map((item) => '${item['url'] ?? ''}')
        .where((url) => url.isNotEmpty)
        .toList();
    return CarListing(
      id: '${map['id'] ?? ''}',
      sellerId: '${map['seller_id'] ?? ''}',
      brand: '${map['brand'] ?? ''}',
      model: '${map['model'] ?? ''}',
      year: int.tryParse('${map['year'] ?? ''}') ?? 0,
      price: num.tryParse('${map['price'] ?? ''}'),
      currency: '${map['currency'] ?? 'USD'}',
      governorate: '${map['governorate'] ?? ''}',
      district: '${map['district'] ?? ''}',
      plateType: '${map['plate_type'] ?? ''}',
      importSpec: '${map['import_spec'] ?? ''}',
      condition: '${map['condition'] ?? ''}',
      mileage: int.tryParse('${map['mileage'] ?? ''}') ?? 0,
      mileageUnit: '${map['mileage_unit'] ?? 'كم'}',
      fuelType: '${map['fuel_type'] ?? ''}',
      transmission: '${map['transmission'] ?? ''}',
      vin: '${map['vin'] ?? ''}',
      description: '${map['description'] ?? ''}',
      sellerName: '${map['seller_name'] ?? ''}',
      sellerPhone: '${map['seller_phone'] ?? ''}',
      showroomName: '${showroom['name'] ?? ''}',
      showroomVerified: showroom['is_verified'] == true,
      acceptsTrade: map['accepts_trade'] == true,
      tradeDetails: '${map['trade_details'] ?? ''}',
      isFeatured: map['is_featured'] == true,
      status: '${map['status'] ?? 'active'}',
      createdAt: DateTime.tryParse('${map['created_at'] ?? ''}') ?? DateTime.now(),
      images: readMedia('normal'),
      videoUrls: readMedia('video'),
    );
  }

  String get formattedPrice {
    if (price == null) return 'السعر عند الاتصال';
    final amount = price!.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    return currency == 'IQD' ? '$amount د.ع' : '\$$amount';
  }
}
