import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ClassroomService {
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  /// Looks up a classroom by joinCode and adds the current user's UID to studentIds.
  Future<Map<String, dynamic>> joinClassroomByCode(String rawCode) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Please sign in first.');
    }

    final normalizedCode = rawCode.trim().toUpperCase();
    if (normalizedCode.isEmpty) {
      throw Exception('Enter a valid class join code.');
    }

    // 1. Find the classroom matching the educator's joinCode
    final query = await _firestore
        .collection('classrooms')
        .where('joinCode', isEqualTo: normalizedCode)
        .limit(1)
        .get();

    if (query.docs.isEmpty) {
      throw Exception('No classroom found with code "$normalizedCode".');
    }

    final classDoc = query.docs.first;
    final classData = classDoc.data();

    // Validate join code explicitly against server document data (H4)
    final serverCode = (classData['joinCode'] as String?)?.trim().toUpperCase();
    if (serverCode != normalizedCode) {
      throw Exception('Invalid join code provided.');
    }

    // 2. Atomically update both classroom studentIds and user classroomIds using a batch write
    final batch = _firestore.batch();
    batch.update(classDoc.reference, {
      'studentIds': FieldValue.arrayUnion([user.uid]),
    });
    batch.set(_firestore.collection('users').doc(user.uid), {
      'classroomIds': FieldValue.arrayUnion([classDoc.id]),
      'inventory': FieldValue.arrayUnion(['classroom_joined']),
    }, SetOptions(merge: true));

    await batch.commit();

    return {'classId': classDoc.id, ...classDoc.data()};
  }

  /// Removes the current learner from a classroom atomically using a batch write.
  Future<void> leaveClassroom(String classId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final batch = _firestore.batch();
    batch.update(_firestore.collection('classrooms').doc(classId), {
      'studentIds': FieldValue.arrayRemove([user.uid]),
    });
    batch.set(_firestore.collection('users').doc(user.uid), {
      'classroomIds': FieldValue.arrayRemove([classId]),
    }, SetOptions(merge: true));

    await batch.commit();
  }

  /// Stream the classrooms the current learner belongs to (for assignedUnitIds).
  Stream<QuerySnapshot<Map<String, dynamic>>> watchMyClassrooms() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      return _firestore
          .collection('classrooms')
          .where('studentIds', isEqualTo: 'NONE')
          .snapshots();
    }
    return _firestore
        .collection('classrooms')
        .where('studentIds', arrayContains: uid)
        .snapshots();
  }
}
