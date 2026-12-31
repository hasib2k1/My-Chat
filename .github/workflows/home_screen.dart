import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/profile_service.dart';
import 'chat_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  final _search = TextEditingController();
  bool _searching = false;
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _results = [];

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  Future<void> _findUsers(String value) async {
    if (value.trim().length < 2) { setState(() { _results = []; _searching = false; }); return; }
    setState(() => _searching = true);
    try {
      final found = await ProfileService().searchUsers(value);
      if (mounted) setState(() { _results = found; _searching = false; });
    } catch (_) {
      if (mounted) setState(() { _results = []; _searching = false; });
    }
  }

  Future<void> _openUser(QueryDocumentSnapshot<Map<String, dynamic>> doc) async {
    final name = (doc.data()['displayName'] as String?) ?? 'My Chat User';
    try {
      final id = await ProfileService().createOrGetDirectChat(otherUid: doc.id, otherName: name);
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(chatId: id, title: name)));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final chats = FirebaseFirestore.instance.collection('users').doc(uid).collection('chats').orderBy('updatedAt', descending: true);
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Chat', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [IconButton(tooltip: 'Sign out', onPressed: () => AuthService().signOut(), icon: const Icon(Icons.logout))],
      ),
      body: _tab == 0 ? _chatList(chats) : _tab == 1 ? _contacts() : _profile(),
      floatingActionButton: _tab == 0 ? FloatingActionButton.extended(onPressed: () => setState(() => _tab = 1), icon: const Icon(Icons.edit), label: const Text('New chat')) : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() { _tab = i; _results = []; _search.clear(); }),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat), label: 'Chats'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Contacts'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }

  Widget _chatList(Query<Map<String, dynamic>> chats) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: chats.snapshots(),
    builder: (context, snap) {
      if (snap.hasError) return const Center(child: Text('Could not load chats. Check Firestore rules.'));
      if (!snap.hasData) return const Center(child: CircularProgressIndicator());
      final docs = snap.data!.docs;
      if (docs.isEmpty) return const Center(child: Text('No conversations yet. Tap New chat to find someone.'));
      return ListView.separated(
        itemCount: docs.length,
        separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
        itemBuilder: (context, i) {
          final d = docs[i].data();
          final title = (d['title'] as String?) ?? 'Conversation';
          return ListTile(
            leading: CircleAvatar(child: Text(title.isEmpty ? '?' : title[0].toUpperCase())),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text((d['lastMessage'] as String?) ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(chatId: docs[i].id, title: title))),
          );
        },
      );
    },
  );

  Widget _contacts() => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(children: [
      TextField(controller: _search, onChanged: _findUsers, decoration: const InputDecoration(labelText: 'Search people by display name', prefixIcon: Icon(Icons.search), border: OutlineInputBorder())),
      const SizedBox(height: 12),
      if (_searching) const LinearProgressIndicator(),
      Expanded(child: _results.isEmpty
        ? const Center(child: Text('Type at least 2 characters to search My Chat users.'))
        : ListView.builder(itemCount: _results.length, itemBuilder: (context, i) {
            final d = _results[i].data();
            final name = (d['displayName'] as String?) ?? 'My Chat User';
            return ListTile(
              leading: CircleAvatar(child: Text(name.isEmpty ? '?' : name[0].toUpperCase())),
              title: Text(name),
              subtitle: const Text('My Chat user'),
              trailing: const Icon(Icons.chat_bubble_outline),
              onTap: () => _openUser(_results[i]),
            );
          })),
    ]),
  );

  Widget _profile() {
    final user = FirebaseAuth.instance.currentUser!;
    return Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
      CircleAvatar(radius: 42, child: Text((user.displayName ?? user.email ?? user.phoneNumber ?? 'M')[0].toUpperCase(), style: const TextStyle(fontSize: 28))),
      const SizedBox(height: 14),
      Text(user.displayName ?? 'My Chat User', style: Theme.of(context).textTheme.titleLarge),
      Text(user.email ?? user.phoneNumber ?? ''),
      const SizedBox(height: 20),
      OutlinedButton.icon(onPressed: () => AuthService().signOut(), icon: const Icon(Icons.logout), label: const Text('Sign out')),
    ])));
  }
}
