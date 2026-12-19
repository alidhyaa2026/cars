
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/car_service.dart';

class ShowroomsScreen extends StatefulWidget {
  const ShowroomsScreen({super.key});

  @override
  State<ShowroomsScreen> createState() => _ShowroomsScreenState();
}

class _ShowroomsScreenState extends State<ShowroomsScreen> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = CarService.fetchShowrooms();
  }

  void _refresh() {
    setState(() {
      _future = CarService.fetchShowrooms();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('المعارض المعتمدة'),
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _refresh();
        },
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return ListView(
                children: const [
                  SizedBox(
                    height: 250,
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
                ],
              );
            }

            if (snapshot.hasError) {
              return ListView(
                children: [
                  SizedBox(
                    height: 320,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'تعذر تحميل المعارض. تحقق من اتصالك وإعدادات قاعدة البيانات.\n${snapshot.error}',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }

            final showrooms = snapshot.data ?? [];

            if (showrooms.isEmpty) {
              return ListView(
                children: [
                  SizedBox(
                    height: 360,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(26),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.storefront_outlined,
                              size: 58,
                              color: Color(0xFF102B55),
                            ),
                            const SizedBox(height: 13),
                            const Text(
                              'المعارض الموثّقة قريباً',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'نراجع بيانات المعارض قبل منح شارة التوثيق. تابعنا لاكتشاف المعارض عند اعتمادها.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.grey,
                                height: 1.6,
                              ),
                            ),
                            const SizedBox(height: 15),
                            OutlinedButton.icon(
                              onPressed: _refresh,
                              icon: const Icon(Icons.refresh),
                              label: const Text('تحديث'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    color: const Color(0xFF102B55),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        color: Colors.white,
                        size: 30,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'شارة التوثيق تعني مراجعة بيانات المعرض، ولا تمثل ضماناً لحالة كل سيارة.',
                          style: TextStyle(
                            color: Colors.white,
                            height: 1.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 15),
                ...showrooms.map(
                  (showroom) => _ShowroomCard(showroom: showroom),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ShowroomCard extends StatelessWidget {
  const _ShowroomCard({required this.showroom});

  final Map<String, dynamic> showroom;

  @override
  Widget build(BuildContext context) {
    final latitude = showroom['latitude'];
    final longitude = showroom['longitude'];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: const Color(0xFFEAF1F8),
                  backgroundImage: showroom['logo_url'] == null
                      ? null
                      : NetworkImage('${showroom['logo_url']}'),
                  child: showroom['logo_url'] == null
                      ? const Icon(
                          Icons.storefront_rounded,
                          color: Color(0xFF102B55),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${showroom['name']}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${showroom['governorate']}',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.verified_rounded,
                  color: Color(0xFF11845D),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${showroom['address'] ?? 'العنوان غير متوفر'}',
              style: const TextStyle(height: 1.5),
            ),
            if (showroom['working_hours'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'ساعات العمل: ${showroom['working_hours']}',
                  style: const TextStyle(color: Colors.grey),
                ),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final phone = CarService.whatsappNumber(
                        '${showroom['phone_whatsapp'] ?? ''}',
                      );

                      if (phone.isEmpty) return;

                      final uri = Uri.parse('https://wa.me/$phone');

                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                    },
                    icon: const Icon(Icons.chat_outlined),
                    label: const Text('تواصل مع المعرض'),
                  ),
                ),
                if (latitude != null && longitude != null) ...[
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    onPressed: () async {
                      final uri = Uri.parse(
                        'https://maps.google.com/?q=$latitude,$longitude',
                      );

                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                    },
                    icon: const Icon(Icons.map_outlined),
                    tooltip: 'فتح الخريطة',
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
