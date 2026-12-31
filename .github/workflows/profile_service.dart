import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfileService {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<void> ensureProfile({String? displayName}) async {
    final user = _auth.currentUser;
    if (user == null) return;
    final ref = _db.collection('users').doc(user.uid);
    final snap = await ref.get();
    if (!snap.exists) {
      await ref.set({
        'uid': user.uid,
        'displayName': (displayName ?? user.displayName ?? 'My Chat User').trim(),
        'email': user.email,
        'phoneNumber': user.phoneNumber,
        'photoUrl': user.photoURL,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      await ref.set({
        'email': user.email,
        'phoneNumber': user.phoneNumber,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> searchUsers(String query) async {
    final q = query.trim();
    if (q.length < 2) return [];
    final result = await _db.collection('users')
        .orderBy('displayName')
        .startAt([q])
        .endAt(['$q\uf8ff'])
        .limit(20)
        .get();
    final myUid = _auth.currentUser?.uid;
    return result.docs.where((d) => d.id != myUid).toList();
  }

  Future<String> createOrGetDirectChat({
    required String otherUid,
    required String otherName,
  }) async {
    final me = _auth.currentUser;
    if (me == null) throw StateError('You must sign in first.');
    if (me.uid == otherUid) throw ArgumentError('Cannot start a chat with yourself.');

    final ids = [me.uid, otherUid]..sort();
    final chatId = '${ids[0]}_${ids[1]}';
    final chatRef = _db.collection('chats').doc(chatId);
    final existing = await chatRef.get();

    if (!existing.exists) {
      final myProfile = await _db.collection('users').doc(me.uid).get();
      final myName = (myProfile.data()?['displayName'] as String?) ?? 'My Chat User';
      final batch = _db.batch();
      batch.set(chatRef, {
        'type': 'direct',
        'memberIds': ids,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'lastMessage': '',
      });
      batch.set(_db.collection('users').doc(me.uid).collection('chats').doc(chatId), {
        'chatId': chatId,
        'title': otherName,
        'otherUid': otherUid,
        'lastMessage': '',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      batch.set(_db.collection('users').doc(otherUid).collection('chats').doc(chatId), {
        'chatId': chatId,
        'title': myName,
        'otherUid': me.uid,
        'lastMessage': '',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
    }
    return chatId;
  }
}
