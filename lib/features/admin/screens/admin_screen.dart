import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  Future<void> _moderate(BuildContext context, String id, String status) async {
    try {
      await FirebaseFirestore.instance.collection('campaigns').doc(id).update({
        'status': status,
        'moderatedAt': FieldValue.serverTimestamp(),
        'moderatedBy': FirebaseAuth.instance.currentUser!.uid,
      });
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(status == 'active' ? 'İçerik yayınlandı.' : 'İçerik reddedildi.')));
    } on FirebaseException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('İşlem yapılamadı: ${e.message ?? e.code}')));
    }
  }

  Future<void> _grantPoints(BuildContext context) async {
    final uid = TextEditingController();
    final amount = TextEditingController(text: '5');
    final reason = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final accepted = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Kullanıcıya puan tanımla'),
      content: Form(key: formKey, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(controller: uid, decoration: const InputDecoration(labelText: 'Kullanıcı UID'),
          validator: (v) => v == null || v.trim().isEmpty ? 'UID gerekli.' : null),
        TextFormField(controller: amount, keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Puan (1-500)'),
          validator: (v) { final n=int.tryParse(v ?? ''); return n == null || n < 1 || n > 500 ? '1 ile 500 arasında olmalı.' : null; }),
        TextFormField(controller: reason, maxLength: 120,
          decoration: const InputDecoration(labelText: 'Açıklama'),
          validator: (v) => v == null || v.trim().length < 3 ? 'Açıklama gerekli.' : null),
      ]))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext,false), child: const Text('Vazgeç')),
        FilledButton(onPressed: () { if(formKey.currentState!.validate()) Navigator.pop(dialogContext,true); },
          child: const Text('Puan tanımla')),
      ],
    ));
    if (accepted != true) { uid.dispose(); amount.dispose(); reason.dispose(); return; }
    try {
      final callable = FirebaseFunctions.instance.httpsCallable('adminGrantPoints');
      await callable.call({'uid':uid.text.trim(),'amount':int.parse(amount.text),'reason':reason.text.trim()});
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Puan güvenli şekilde tanımlandı.')));
    } on FirebaseFunctionsException catch(e) {
      if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Puan tanımlanamadı: ${e.message ?? e.code}')));
    } finally { uid.dispose(); amount.dispose(); reason.dispose(); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Yönetici • İçerik onayı'),
      backgroundColor: AppColors.primaryRed, foregroundColor: Colors.white,
      actions: [IconButton(tooltip:'Puan tanımla', onPressed:() => _grantPoints(context), icon:const Icon(Icons.add_card))]),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('campaigns').where('status', isEqualTo: 'pending').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text('Bekleyen içerikler yüklenemedi.'));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return const Center(child: Text('Onay bekleyen içerik yok.'));
        return ListView.builder(
          padding: const EdgeInsets.all(16), itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index], data = doc.data();
            return Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(data['title'] as String? ?? 'Başlıksız',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 6),
                SelectableText(data['youtubeUrl'] as String? ?? ''),
                if ((data['description'] as String? ?? '').isNotEmpty)
                  Padding(padding: const EdgeInsets.only(top: 6), child: Text(data['description'] as String)),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: OutlinedButton(onPressed: () => _moderate(context, doc.id, 'rejected'),
                    child: const Text('Reddet'))),
                  const SizedBox(width: 10),
                  Expanded(child: FilledButton(style: FilledButton.styleFrom(backgroundColor: AppColors.primaryRed),
                    onPressed: () => _moderate(context, doc.id, 'active'), child: const Text('Yayınla'))),
                ]),
              ],
            )));
          },
        );
      },
    ),
  );
}
