import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_profile_model.dart';

class UserRepository {
  static final UserRepository _instance = UserRepository._internal();
  factory UserRepository() => _instance;
  UserRepository._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  UserProfileModel? _cachedProfile;

  User? get currentUser => _auth.currentUser;

  /// Load user profile with in-memory caching to avoid repeated Firestore queries
  Future<UserProfileModel?> getUserProfile({bool forceRefresh = false}) async {
    final uid = currentUser?.uid;
    if (uid == null) return null;

    if (_cachedProfile != null && !forceRefresh) {
      return _cachedProfile;
    }

    final doc = await _firestore.collection('users').doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;

    _cachedProfile = UserProfileModel.fromFirestore(uid, doc.data()!);
    return _cachedProfile;
  }

  /// Update user profile & invalidate cache
  Future<void> updateUserProfile(UserProfileModel profile) async {
    final uid = currentUser?.uid ?? profile.uid;
    await _firestore.collection('users').doc(uid).set(
          profile.toFirestore(),
          SetOptions(merge: true),
        );
    _cachedProfile = profile;
  }

  /// Save prediction history into users/{uid}/predictions/{id} subcollection
  Future<void> savePredictionHistory(String category, Map<String, dynamic> data) async {
    final uid = currentUser?.uid;
    if (uid == null) return;

    await _firestore
        .collection('users')
        .doc(uid)
        .collection('predictions')
        .add({
      'category': category,
      'data': data,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  void clearCache() {
    _cachedProfile = null;
  }
}
