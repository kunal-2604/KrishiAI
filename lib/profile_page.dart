import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/agri_card.dart';
import 'login.dart';
import 'map_screen.dart';
import 'models/user_profile_model.dart';
import 'repositories/user_repository.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _nameController = TextEditingController();
  final UserRepository _userRepo = UserRepository();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? _selectedCropType;
  String? _selectedCropStage;
  String? _selectedSoilType;
  String? _selectedCountry;
  String? _selectedState;
  String? _selectedCity;
  double? _latitude;
  double? _longitude;

  bool _isLoading = false;
  bool _isLocationFetched = false;
  bool _isFetchingLocation = false;

  final List<String> _cropTypes = ["Wheat", "Rice", "Tomato", "Maize", "Cotton", "Potato", "Soybean", "Sugarcane"];
  final List<String> _cropStages = ["Seedling", "Vegetative", "Flowering", "Harvesting"];
  final List<String> _soilTypes = ["Loamy", "Sandy", "Clayey", "Silt", "Peat"];

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _fetchUserData() async {
    setState(() => _isLoading = true);
    final profile = await _userRepo.getUserProfile();

    if (profile != null) {
      setState(() {
        _nameController.text = profile.name;
        _selectedCropType = _findMatching(profile.cropType, _cropTypes);
        _selectedCropStage = _findMatching(profile.cropStage, _cropStages);
        _selectedSoilType = _findMatching(profile.soilType, _soilTypes);
        _selectedCountry = profile.country;
        _selectedState = profile.state;
        _selectedCity = profile.city;
        _latitude = profile.latitude;
        _longitude = profile.longitude;
        _isLocationFetched = _selectedCity != null &&
            _selectedCity!.isNotEmpty &&
            _latitude != null &&
            _longitude != null;
      });
    }
    setState(() => _isLoading = false);
  }

  String? _findMatching(String? raw, List<String> options) {
    if (raw == null) return null;
    for (var opt in options) {
      if (opt.toLowerCase() == raw.toLowerCase()) return opt;
    }
    return null;
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isFetchingLocation = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _showToast("Location services are disabled on device.", AppColors.accentRed);
        return;
      }

      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.denied) {
          _showToast("Location permission denied.", AppColors.accentRed);
          return;
        }
      }

      if (perm == LocationPermission.deniedForever) {
        _showToast("Location permanently denied. Please enable in settings.", AppColors.accentRed);
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 25),
      );

      final places = await Geocoding().placemarkFromCoordinates(position.latitude, position.longitude);
      if (places.isEmpty) throw Exception("No address found for coordinates");

      final p = places.first;
      setState(() {
        _selectedCountry = p.country ?? '';
        _selectedState = p.administrativeArea ?? '';
        _selectedCity = p.locality?.isNotEmpty == true ? p.locality : (p.subAdministrativeArea ?? '');
        _latitude = position.latitude;
        _longitude = position.longitude;
        _isLocationFetched = true;
      });
      _showToast("GPS coordinates acquired!", AppColors.accentGreen);
    } catch (e) {
      _showToast("Location error: $e", AppColors.accentRed);
    } finally {
      setState(() => _isFetchingLocation = false);
    }
  }

  Future<void> _openMapLocationPicker() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (context) => OpenStreetMapLocationPicker(
          initialLatitude: _latitude,
          initialLongitude: _longitude,
        ),
      ),
    );

    if (result != null) {
      setState(() {
        _latitude = result['latitude'];
        _longitude = result['longitude'];
        _selectedCountry = result['country'];
        _selectedState = result['state'];
        _selectedCity = result['city'];
        _isLocationFetched = true;
      });
      _showToast("Location selected from map!", AppColors.accentGreen);
    }
  }

  void _showLocationPickerModal() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      backgroundColor: AppColors.surface,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              "Select Location Method",
              style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.my_location_rounded, color: AppColors.primary),
              ),
              title: Text("Use Device GPS", style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
              subtitle: Text("Auto-detect current coordinates", style: GoogleFonts.inter(fontSize: 12)),
              onTap: () {
                Navigator.pop(context);
                _getCurrentLocation();
              },
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.accentGreen.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.map_rounded, color: AppColors.accentGreen),
              ),
              title: Text("Choose on Interactive Map", style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
              subtitle: Text("Pin your farm using OpenStreetMap", style: GoogleFonts.inter(fontSize: 12)),
              onTap: () {
                Navigator.pop(context);
                _openMapLocationPicker();
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _showToast(String msg, Color bg) {
    Fluttertoast.showToast(msg: msg, backgroundColor: bg, textColor: Colors.white);
  }

  void _saveProfile() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showToast("Please enter farmer name", AppColors.accentRed);
      return;
    }

    if (!_isLocationFetched) {
      _showToast("Please acquire or set your farm location", AppColors.accentAmber);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final user = _userRepo.currentUser;
      if (user == null) throw Exception("User session not found");

      final updatedProfile = UserProfileModel(
        uid: user.uid,
        name: name,
        email: user.email ?? '',
        cropType: _selectedCropType?.toLowerCase(),
        cropStage: _selectedCropStage?.toLowerCase(),
        soilType: _selectedSoilType?.toLowerCase(),
        country: _selectedCountry,
        state: _selectedState,
        city: _selectedCity,
        latitude: _latitude,
        longitude: _longitude,
      );

      await _userRepo.updateUserProfile(updatedProfile);
      _showToast("Farm profile updated successfully!", AppColors.primary);
    } catch (e) {
      _showToast("Update failed: $e", AppColors.accentRed);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text("Sign Out", style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        content: const Text("Are you sure you want to sign out of your farm account?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accentRed),
            child: const Text("Sign Out"),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      _userRepo.clearCache();
      await _auth.signOut();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          "Farm Profile",
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        actions: [
          IconButton(
            tooltip: "Sign Out",
            icon: const Icon(Icons.logout_rounded, color: AppColors.accentRed, size: 22),
            onPressed: _confirmLogout,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.primary))
          : SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Farmer Info
                  const AgriSectionHeader(title: "Farmer Identity"),
                  AgriCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Farmer / Farm Name", style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            hintText: "Enter farmer name",
                            prefixIcon: Icon(Icons.person_outline_rounded, color: AppColors.textMuted),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Crop & Soil Setup
                  const AgriSectionHeader(title: "Crop & Soil Configuration"),
                  AgriCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        DropdownButtonFormField<String>(
                          value: _selectedCropType,
                          decoration: const InputDecoration(
                            labelText: "Target Crop",
                            prefixIcon: Icon(Icons.grass_rounded, color: AppColors.primary),
                          ),
                          items: _cropTypes.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                          onChanged: (v) => setState(() => _selectedCropType = v),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: _selectedCropStage,
                          decoration: const InputDecoration(
                            labelText: "Growth Stage",
                            prefixIcon: Icon(Icons.nature_rounded, color: AppColors.accentGreen),
                          ),
                          items: _cropStages.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                          onChanged: (v) => setState(() => _selectedCropStage = v),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: _selectedSoilType,
                          decoration: const InputDecoration(
                            labelText: "Soil Classification",
                            prefixIcon: Icon(Icons.landscape_rounded, color: AppColors.accentAmber),
                          ),
                          items: _soilTypes.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                          onChanged: (v) => setState(() => _selectedSoilType = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Geospatial Farm Location
                  const AgriSectionHeader(title: "Geospatial Location"),
                  AgriCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Farm Coordinates",
                              style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                            ElevatedButton.icon(
                              onPressed: _isFetchingLocation ? null : _showLocationPickerModal,
                              icon: _isFetchingLocation
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : Icon(_isLocationFetched ? Icons.check_circle_rounded : Icons.add_location_rounded, size: 16),
                              label: Text(
                                _isLocationFetched ? "Update GPS" : "Set Location",
                                style: const TextStyle(fontSize: 12),
                              ),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                backgroundColor: _isLocationFetched ? AppColors.accentGreen : AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (_isLocationFetched)
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.location_on, size: 18, color: AppColors.primary),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        "${_selectedCity ?? ''}, ${_selectedState ?? ''}, ${_selectedCountry ?? ''}",
                                        style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "Lat: ${_latitude?.toStringAsFixed(5)}, Lon: ${_longitude?.toStringAsFixed(5)}",
                                  style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.accentAmber.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.accentAmber.withValues(alpha: 0.25)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.warning_amber_rounded, color: AppColors.accentAmber, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    "Location is required to calculate agro-weather and local evapotranspiration.",
                                    style: GoogleFonts.inter(fontSize: 12, color: AppColors.accentAmber),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Save Profile Button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _saveProfile,
                      icon: const Icon(Icons.save_rounded),
                      label: Text(
                        "Save Farm Settings",
                        style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }
}
