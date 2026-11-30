import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

class WalletScreen extends StatelessWidget {
  final User user;
  const WalletScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final profile = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final history = profile.collection('walletTransactions').orderBy('createdAt', descending: true).limit(50);
    return Scaffold(
      appBar: AppBar(title: const Text('Puan cüzdanım', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.primaryRed, foregroundColor: Colors.white),
      body: StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
        stream: profile.snapshots(),
        builder: (context,snapshot) {
          if (snapshot.hasError) return const Center(child: Text('Cüzdan bilgisi yüklenemedi.'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final points=(snapshot.data!.data()?['points'] as num?)?.toInt() ?? 0;
          return ListView(padding: const EdgeInsets.all(16), children: [
            Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(
              color: AppColors.primaryRed, borderRadius: BorderRadius.circular(20)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('TOPLAM PUAN', style: TextStyle(color: Colors.white70, letterSpacing: 1.2)),
                const SizedBox(height: 10),
                Row(children: [const Icon(Icons.stars_rounded,color: Colors.white,size:34),const SizedBox(width:10),
                  Text('$points',style: const TextStyle(color: Colors.white,fontSize:36,fontWeight: FontWeight.bold))]),
                const SizedBox(height: 8),
                const Text('Yt Mutual puan bakiyen',style: TextStyle(color: Colors.white70)),
              ]),
            ),
            const SizedBox(height: 18),
            const Text('Puan hareketleri',style: TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
            const SizedBox(height: 8),
            StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
              stream: history.snapshots(),
              builder: (context,items) {
                if (items.hasError) return const Text('Puan geçmişi yüklenemedi.');
                if (!items.hasData) return const Center(child:CircularProgressIndicator());
                if (items.data!.docs.isEmpty) return const Card(child: Padding(
                  padding: EdgeInsets.all(16), child: Text('Henüz doğrulanmış puan hareketi yok. Puanlar yalnızca sunucu tarafından onaylanan uygulama içi işlemlerle eklenebilir.')));
                return Column(children: items.data!.docs.map((doc) {
                  final d=doc.data(), amount=(d['amount'] as num?)?.toInt() ?? 0;
                  final created=d['createdAt'];
                  final date=created is Timestamp ? created.toDate().toLocal().toString().substring(0,16) : 'Tarih bekleniyor';
                  return Card(child: ListTile(
                    leading: Icon(amount >= 0 ? Icons.add_circle_outline : Icons.remove_circle_outline,
                      color: amount >= 0 ? Colors.green : AppColors.primaryRed),
                    title: Text(d['reason'] as String? ?? 'Puan hareketi'),
                    subtitle: Text(date),
                    trailing: Text('${amount >= 0 ? '+' : ''}$amount',
                      style: TextStyle(fontWeight: FontWeight.bold,color: amount >= 0 ? Colors.green : AppColors.primaryRed)),
                  ));
                }).toList());
              },
            ),
            const SizedBox(height: 14),
            const Text('YouTube izlenmesi, beğenisi veya aboneliği karşılığında puan verilmez.',
              style: TextStyle(color: Colors.black54)),
          ]);
        },
      ),
    );
  }
}
