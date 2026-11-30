import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

class NotificationScreen extends StatelessWidget {
  final String uid;
  const NotificationScreen({super.key, required this.uid});

  @override
  Widget build(BuildContext context) {
    final ref = FirebaseFirestore.instance.collection('users').doc(uid).collection('notifications');
    return Scaffold(
      appBar: AppBar(title: const Text('Bildirimler'), backgroundColor: AppColors.primaryRed, foregroundColor: Colors.white),
      body: StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
        stream: ref.orderBy('createdAt', descending: true).limit(50).snapshots(),
        builder: (context,snapshot) {
          if (snapshot.hasError) return const Center(child: Text('Bildirimler yüklenemedi.'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) return const Center(child: Text('Henüz bildirimin yok.'));
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            separatorBuilder: (_,__) => const SizedBox(height: 6),
            itemBuilder: (context,index) {
              final doc=docs[index], data=doc.data();
              final read=data['readAt'] != null;
              return Card(child: ListTile(
                leading: Icon(read ? Icons.notifications_none : Icons.notifications_active, color: AppColors.primaryRed),
                title: Text(data['title'] as String? ?? 'Yt Mutual', style: TextStyle(fontWeight: read ? FontWeight.normal : FontWeight.bold)),
                subtitle: Text(data['body'] as String? ?? ''),
                trailing: read ? null : IconButton(
                  tooltip: 'Okundu işaretle',
                  icon: const Icon(Icons.done),
                  onPressed: () => doc.reference.update({'readAt': FieldValue.serverTimestamp()}),
                ),
              ));
            },
          );
        },
      ),
    );
  }
}
