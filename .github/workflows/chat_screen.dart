import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ChatScreen extends StatefulWidget {
  final String chatId, title;
  const ChatScreen({super.key, required this.chatId, required this.title});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _text = TextEditingController();
  bool _sending = false;
  @override
  void dispose() { _text.dispose(); super.dispose(); }

  Future<void> _send() async {
    final value = _text.text.trim();
    if (value.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final db = FirebaseFirestore.instance;
      final chat = db.collection('chats').doc(widget.chatId);
      final message = chat.collection('messages').doc();
      final batch = db.batch();
      batch.set(message, {
        'senderId': uid, 'type': 'text', 'text': value,
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.update(chat, {'lastMessage': value, 'updatedAt': FieldValue.serverTimestamp()});
      final chatSnap = await chat.get();
      final members = List<String>.from(chatSnap.data()?['memberIds'] ?? []);
      for (final member in members) {
        batch.set(db.collection('users').doc(member).collection('chats').doc(widget.chatId), {
          'lastMessage': value, 'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      await batch.commit();
      _text.clear();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Message failed: $e')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final stream = FirebaseFirestore.instance.collection('chats').doc(widget.chatId)
      .collection('messages').orderBy('createdAt').snapshots();
    return Scaffold(
      appBar: AppBar(title: Text(widget.title), subtitle: const Text('My Chat')),
      body: Column(children: [
        Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: stream,
          builder: (context, snap) {
            if (snap.hasError) return const Center(child: Text('Unable to load messages.'));
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final docs = snap.data!.docs;
            if (docs.isEmpty) return const Center(child: Text('Say hello 👋'));
            return ListView.builder(
              reverse: true, padding: const EdgeInsets.all(14), itemCount: docs.length,
              itemBuilder: (context, i) {
                final d = docs[docs.length - 1 - i].data();
                final mine = d['senderId'] == uid;
                return Align(
                  alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 290),
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: mine ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text((d['text'] as String?) ?? '[Media]', style: TextStyle(color: mine ? Colors.white : null)),
                  ),
                );
              },
            );
          },
        )),
        SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 12), child: Row(children: [
          Expanded(child: TextField(controller: _text, textInputAction: TextInputAction.send, onSubmitted: (_) => _send(), decoration: InputDecoration(hintText: 'Message', filled: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(26), borderSide: BorderSide.none)))),
          const SizedBox(width: 8),
          IconButton.filled(onPressed: _sending ? null : _send, icon: const Icon(Icons.send_rounded)),
        ]))),
      ]),
    );
  }
}
