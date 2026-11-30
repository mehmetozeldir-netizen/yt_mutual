import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';

class HomeScreen extends StatelessWidget {
  final String ownerUid;
  final String taskType;
  final bool isActive;
  const HomeScreen({super.key, required this.ownerUid, this.taskType = 'İzle', this.isActive = true});

  String get _heading => switch (taskType) {
    'Abone Ol' => 'İçerik üreticilerini keşfet',
    'Beğen' => 'Topluluk videolarını keşfet',
    _ => 'Videoları keşfet',
  };

  String get _description => switch (taskType) {
    'Abone Ol' => 'Yeni kanalları ve üreticileri incele. Kanalı kendin değerlendirmek için YouTube’da aç.',
    'Beğen' => 'Toplulukta paylaşılan videoları keşfet ve içerik hakkında kendi kararını ver.',
    _ => 'Yönetici onayından geçmiş gerçek YouTube içeriklerini keşfet.',
  };

  Future<void> _openVideo(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme || !{'youtube.com','www.youtube.com','m.youtube.com','youtu.be','www.youtu.be'}.contains(uri.host.toLowerCase())) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Geçersiz YouTube bağlantısı.')));
      return;
    }
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('YouTube bağlantısı açılamadı.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = FirebaseFirestore.instance.collection('campaigns')
      .where('status', isEqualTo: 'active').limit(60);
    return ColoredBox(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: query.snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return const Center(child: Text('İçerikler yüklenemedi. İnternet bağlantını kontrol et.'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final docs = [...snapshot.data!.docs]
              ..sort((a,b) {
                final ad = a.data()['createdAt'];
                final bd = b.data()['createdAt'];
                if (ad is Timestamp && bd is Timestamp) return bd.compareTo(ad);
                return 0;
              });
            if (docs.isEmpty) {
              return Center(child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.video_library_outlined, color: AppColors.primaryRed, size: 58),
                  const SizedBox(height: 12),
                  Text(_heading, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  const Text('Şu anda yayınlanmış içerik bulunmuyor. Daha sonra tekrar kontrol et.',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
                ]),
              ));
            }
            return CustomScrollView(slivers: [
              SliverToBoxAdapter(child: Padding(
                padding: const EdgeInsets.fromLTRB(16,16,16,10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_heading, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 5),
                  Text(_description, style: const TextStyle(color: Colors.black54, height: 1.35)),
                ]),
              )),
              SliverList(delegate: SliverChildBuilderDelegate((context,index) {
                final data = docs[index].data();
                final videoId = data['videoId'] as String? ?? '';
                final url = data['youtubeUrl'] as String? ?? '';
                final title = data['title'] as String? ?? 'YouTube içeriği';
                final description = data['description'] as String? ?? '';
                return Card(
                  margin: const EdgeInsets.fromLTRB(14,6,14,8),
                  clipBehavior: Clip.antiAlias,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: AppColors.borderLight),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(videoId))
                      AspectRatio(aspectRatio: 16/9, child: Image.network(
                        'https://img.youtube.com/vi/$videoId/hqdefault.jpg',
                        fit: BoxFit.cover,
                        errorBuilder: (_,__,___) => const ColoredBox(color: Color(0xFFF1F1F1),
                          child: Center(child: Icon(Icons.play_circle_outline, size: 48))),
                      )),
                    Padding(padding: const EdgeInsets.fromLTRB(14,12,14,14), child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        if (description.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(description, maxLines: 3, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.black54)),
                        ],
                        const SizedBox(height: 10),
                        SizedBox(width: double.infinity, child: FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: AppColors.primaryRed),
                          onPressed: url.isEmpty ? null : () => _openVideo(context,url),
                          icon: const Icon(Icons.open_in_new),
                          label: const Text('YouTube’da aç'),
                        )),
                      ],
                    )),
                  ]),
                );
              }, childCount: docs.length)),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ]);
          },
        ),
      ),
    );
  }
}
