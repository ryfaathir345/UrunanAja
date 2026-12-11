import 'package:cloud_firestore/cloud_firestore.dart';

abstract class FirestoreService {
  FirebaseFirestore get firestore;

  // Koleksi Root
  CollectionReference<Map<String, dynamic>> get usersCollection;
  CollectionReference<Map<String, dynamic>> get householdsCollection;
  CollectionReference<Map<String, dynamic>> get invitesCollection;

  // Subkoleksi Rumah
  CollectionReference<Map<String, dynamic>> membersCollection(String hid);
  CollectionReference<Map<String, dynamic>> transactionsCollection(String hid);
  CollectionReference<Map<String, dynamic>> debtsCollection(String hid);
  CollectionReference<Map<String, dynamic>> choresCollection(String hid);
  CollectionReference<Map<String, dynamic>> activityCollection(String hid);
}

class FirestoreServiceImpl implements FirestoreService {
  final FirebaseFirestore _firestore;

  FirestoreServiceImpl({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  FirebaseFirestore get firestore => _firestore;

  @override
  CollectionReference<Map<String, dynamic>> get usersCollection =>
      _firestore.collection('users');

  @override
  CollectionReference<Map<String, dynamic>> get householdsCollection =>
      _firestore.collection('households');

  @override
  CollectionReference<Map<String, dynamic>> get invitesCollection =>
      _firestore.collection('invites');

  @override
  CollectionReference<Map<String, dynamic>> membersCollection(String hid) =>
      _firestore.collection('households').doc(hid).collection('members');

  @override
  CollectionReference<Map<String, dynamic>> transactionsCollection(
    String hid,
  ) => _firestore.collection('households').doc(hid).collection('transactions');

  @override
  CollectionReference<Map<String, dynamic>> debtsCollection(String hid) =>
      _firestore.collection('households').doc(hid).collection('debts');

  @override
  CollectionReference<Map<String, dynamic>> choresCollection(String hid) =>
      _firestore.collection('households').doc(hid).collection('chores');

  @override
  CollectionReference<Map<String, dynamic>> activityCollection(String hid) =>
      _firestore.collection('households').doc(hid).collection('activity');
}
