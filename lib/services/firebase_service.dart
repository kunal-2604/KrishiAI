import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_profile_model.dart';
import '../repositories/user_repository.dart';

class FirebaseService {
  final UserRepository _repository = UserRepository();

  User? get currentUser => _repository.currentUser;

  Future<UserProfileModel?> getUserProfile({bool forceRefresh = false}) async {
    return _repository.getUserProfile(forceRefresh: forceRefresh);
  }

  Future<void> updateUserProfile(UserProfileModel profile) async {
    return _repository.updateUserProfile(profile);
  }

  Future<void> savePredictionHistory(String category, Map<String, dynamic> data) async {
    return _repository.savePredictionHistory(category, data);
  }
}
