
import 'package:flutter/material.dart';

import '../data/iraq_catalog.dart';
import '../models/car_listing.dart';
import '../services/car_service.dart';
import 'car_details_screen.dart';
import 'car_request_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.profile,
    required this.onAddCar,
    required this.onSignIn,
  });

  final Map<String, dynamic>? profile;
  final VoidCallback onAddCar;
  final VoidCallback onSignIn;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();

  String _governorate = '';
  String _brand = '';
  String _category = 'all';

  bool _loading = true;
  String? _error;

  List<CarListing> _cars = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final rows = await CarService.fetchCars(
        query: _searchController.text,
        governorate: _governorate,
        brand: _brand,
        category: _category,
      );

      if (!mounted) return;

      setState(() {
        _cars = rows.map(CarListing.fromMap).toList();
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error =
            'تعذر تحميل السيارات. تحقق من الاتصال أو إعدادات قاعدة البيانات.';
        _loading = false;
      });
    }
  }

  void _search() => _load();

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 760;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 18,
        title: Row(
          children: [
            Container(
              width: 39,
              height: 39,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.directions_car_filled_rounded,
                color: Colors.white,
                size: 23,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'معارض العراق',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'سوق السيارات الإلكتروني',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _load,
            tooltip: 'تحديث الإعلانات',
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 7),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _hero(context, wide)),
            SliverToBoxAdapter(child: _searchPanel(context, wide)),
            SliverToBoxAdapter(child: _categories(context)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 22, 18, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _categoryTitle,
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            _loading
                                ? 'جاري جلب الإعلانات'
                                : '${_cars.length} إعلان متاح',
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CarRequestScreen(
                            onSignIn: widget.onSignIn,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.manage_search_rounded),
                      label: const Text('ابحث لي'),
                    ),
                    if (widget.profile == null)
                      TextButton.icon(
                        onPressed: widget.onAddCar,
                        icon: const Icon(Icons.add),
                        label: const Text('أعلن عن سيارتك'),
                      ),
                  ],
                ),
              ),
            ),
            if (_loading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_error != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptyState(
                  icon: Icons.cloud_off,
                  title: 'ما قدرنا نحمّل الإعلانات',
                  subtitle: _error!,
                  action: 'إعادة المحاولة',
                  onPressed: _load,
                ),
              )
            else if (_cars.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptyState(
                  icon: Icons.directions_car_outlined,
                  title: 'ماكو سيارات بهذي الفلاتر',
                  subtitle:
                      'غيّر خيارات البحث، أو أضف سيارتك حتى يبدأ السوق يكبر.',
                  action: 'أضف سيارتك',
                  onPressed: widget.onAddCar,
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
                sliver: SliverGrid.builder(
                  itemCount: _cars.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: wide ? 3 : 1,
                    mainAxisExtent: wide ? 360 : 370,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                  ),
                  itemBuilder: (context, index) => _CarCard(
                    car: _cars[index],
                    profile: widget.profile,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String get _categoryTitle => switch (_category) {
        'new' => 'وصلت حديثاً',
        'zero' => 'سيارات صفر / جديدة',
        'trade' => 'تقبل المراوس',
        'under10' => 'أقل من 10 آلاف دولار',
        _ => 'سيارات تستاهل تشوفها',
      };

  Widget _hero(BuildContext context, bool wide) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: EdgeInsets.all(wide ? 28 : 21),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF102B55),
            Color(0xFF1A4C78),
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .13),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Text(
                    'كل العراق، سوق واحد',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 13),
                Text(
                  'دور على سيارتك\nبراحتك وبثقة',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: wide ? 29 : 25,
                    fontWeight: FontWeight.w800,
                    height: 1.18,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'أسعار واضحة، مواصفات من السوق العراقي، وتواصل مباشر.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .82),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 17),
                FilledButton.icon(
                  onPressed: widget.onAddCar,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('أعلن عن سيارتك'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF28A875),
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          if (wide) ...[
            const SizedBox(width: 12),
            const Icon(
              Icons.directions_car_filled_rounded,
              size: 104,
              color: Color(0xBFFFFFFF),
            ),
          ],
        ],
      ),
    );
  }

  Widget _searchPanel(BuildContext context, bool wide) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              TextField(
                controller: _searchController,
                onSubmitted: (_) => _search(),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'ابحث عن الشركة أو الموديل أو المحافظة',
                  suffixIcon: IconButton(
                    onPressed: _search,
                    icon: const Icon(Icons.arrow_forward_rounded),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _governorate,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'المحافظة',
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('كل المحافظات'),
                        ),
                        ...IraqCatalog.governorates.map(
                          (x) => DropdownMenuItem(
                            value: x,
                            child: Text(x),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _governorate = value ?? '';
                        });
                        _load();
                      },
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _brand,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'الشركة',
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('كل الشركات'),
                        ),
                        ...IraqCatalog.brands.map(
                          (x) => DropdownMenuItem(
                            value: x,
                            child: Text(x),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _brand = value ?? '';
                        });
                        _load();
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _categories(BuildContext context) {
    const entries = [
      ('all', 'الكل', Icons.grid_view_rounded),
      ('new', 'وصل حديثاً', Icons.fiber_new_rounded),
      ('zero', 'صفر / زيرو', Icons.auto_awesome_rounded),
      ('trade', 'يقبل المراوس', Icons.swap_horiz_rounded),
      ('under10', 'أقل من 10 شدات', Icons.savings_outlined),
    ];

    return SizedBox(
      height: 58,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 13, 16, 0),
        scrollDirection: Axis.horizontal,
        itemCount: entries.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final entry = entries[i];
          final selected = _category == entry.$1;

          return ChoiceChip(
            selected: selected,
            onSelected: (_) {
              setState(() {
                _category = entry.$1;
              });
              _load();
            },
            avatar: Icon(
              entry.$3,
              size: 17,
              color: selected
                  ? Colors.white
                  : Theme.of(context).colorScheme.primary,
            ),
            label: Text(entry.$2),
            selectedColor: Theme.of(context).colorScheme.primary,
            labelStyle: TextStyle(
              color: selected ? Colors.white : null,
              fontWeight: FontWeight.w700,
            ),
          );
        },
      ),
    );
  }
}

class _CarCard extends StatelessWidget {
  const _CarCard({
    required this.car,
    required this.profile,
  });

  final CarListing car;
  final Map<String, dynamic>? profile;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CarDetailsScreen(
              car: car,
              profile: profile,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (car.images.isNotEmpty)
                    Image.network(
                      car.images.first,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const _CarPlaceholder(),
                    )
                  else
                    const _CarPlaceholder(),
                  Positioned(
                    top: 11,
                    right: 11,
                    child: _Badge(
                      label: car.isFeatured
                          ? 'لقطة اليوم'
                          : car.status == 'trial_active'
                              ? 'إعلان جديد'
                              : car.condition,
                      color: car.isFeatured
                          ? const Color(0xFFDE9A2A)
                          : const Color(0xFF102B55),
                    ),
                  ),
                  if (car.showroomVerified)
                    const Positioned(
                      bottom: 11,
                      right: 11,
                      child: _Badge(
                        label: 'معرض موثّق',
                        color: Color(0xFF11845D),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${car.brand} ${car.model}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        '${car.year}',
                        style: TextStyle(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    car.formattedPrice,
                    style: const TextStyle(
                      color: Color(0xFF11845D),
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.place_outlined,
                        size: 15,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurfaceVariant,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          '${car.governorate}${car.district.isNotEmpty ? ' · ${car.district}' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Text(
                        carAgeLabel(car.createdAt),
                        style: TextStyle(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      _TinySpec(
                        icon: Icons.speed_rounded,
                        label: car.mileage > 0
                            ? '${car.mileage} ${car.mileageUnit}'
                            : 'العداد غير محدد',
                      ),
                      const SizedBox(width: 12),
                      _TinySpec(
                        icon: Icons.local_gas_station_outlined,
                        label:
                            car.fuelType.isEmpty ? '—' : car.fuelType,
                      ),
                      const Spacer(),
                      if (car.acceptsTrade)
                        const Icon(
                          Icons.swap_horiz_rounded,
                          size: 19,
                          color: Color(0xFF11845D),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CarPlaceholder extends StatelessWidget {
  const _CarPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFE4EAF1),
      child: const Center(
        child: Icon(
          Icons.directions_car_filled_rounded,
          size: 64,
          color: Color(0xFF8FA1B5),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _TinySpec extends StatelessWidget {
  const _TinySpec({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 15,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.action,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 55,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onPressed,
              child: Text(action),
            ),
          ],
        ),
      ),
    );
  }
}

/// إظهار عمر الإعلان باللغة العربية.
String carAgeLabel(DateTime date) {
  final difference = DateTime.now().difference(date);

  if (difference.isNegative || difference.inMinutes < 1) {
    return 'الآن';
  }

  if (difference.inMinutes < 60) {
    return 'منذ ${difference.inMinutes} دقيقة';
  }

  if (difference.inHours < 24) {
    return 'منذ ${difference.inHours} ساعة';
  }

  if (difference.inDays < 7) {
    return 'منذ ${difference.inDays} يوم';
  }

  if (difference.inDays < 30) {
    return 'منذ ${difference.inDays ~/ 7} أسبوع';
  }

  if (difference.inDays < 365) {
    return 'منذ ${difference.inDays ~/ 30} شهر';
  }

  return 'منذ ${difference.inDays ~/ 365} سنة';
}
