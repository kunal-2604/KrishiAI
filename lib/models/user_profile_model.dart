class UserProfileModel {
  final String uid;
  final String name;
  final String email;
  final String? cropType;
  final String? cropStage;
  final String? soilType;
  final String? country;
  final String? state;
  final String? city;
  final double? latitude;
  final double? longitude;

  UserProfileModel({
    required this.uid,
    required this.name,
    required this.email,
    this.cropType,
    this.cropStage,
    this.soilType,
    this.country,
    this.state,
    this.city,
    this.latitude,
    this.longitude,
  });

  factory UserProfileModel.fromFirestore(String uid, Map<String, dynamic> data) {
    return UserProfileModel(
      uid: uid,
      name: (data['name'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      cropType: data['cropType'] as String?,
      cropStage: data['cropStage'] as String?,
      soilType: data['soilType'] as String?,
      country: data['country'] as String?,
      state: data['state'] as String?,
      city: data['city'] as String?,
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'email': email,
      'cropType': cropType,
      'cropStage': cropStage,
      'soilType': soilType,
      'country': country,
      'state': state,
      'city': city,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}
