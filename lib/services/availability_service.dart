import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AvailabilityService {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String get _uid => _auth.currentUser!.uid;

  /// Stream data staff yang sedang login (real-time)
  Stream<DocumentSnapshot<Map<String, dynamic>>> myDocStream() {
    return _db.collection('users').doc(_uid).snapshots();
  }

  /// Update status availability staff
  Future<void> updateAvailability({
    required String status,
    String note = '',
  }) async {
    await _db.collection('users').doc(_uid).set({
      'availability': {
        'status': status,
        'note': note,
        'updatedAt': FieldValue.serverTimestamp(),
      }
    }, SetOptions(merge: true));
  }

  /// Untuk sisi User nanti: lihat semua staff yang available
  Stream<QuerySnapshot<Map<String, dynamic>>> availableStaffStream() {
    return _db
        .collection('users')
        .where('role', isEqualTo: 'staff')
        .where('availability.status', isEqualTo: 'available')
        .snapshots();
  }
}
