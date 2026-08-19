import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'core/theme/app_theme.dart';

class OpenStreetMapLocationPicker extends StatefulWidget {
  final double? initialLatitude;
  final double? initialLongitude;

  const OpenStreetMapLocationPicker({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
  });

  @override
  State<OpenStreetMapLocationPicker> createState() => _OpenStreetMapLocationPickerState();
}

class _OpenStreetMapLocationPickerState extends State<OpenStreetMapLocationPicker> {
  final MapController _mapController = MapController();
  LatLng? _selectedLocation;
  String? _selectedAddress;
  bool _isLoadingAddress = false;
  bool _isConfirming = false;
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _searchSuggestions = [];
  Timer? _debounce;

  static const LatLng defaultLocation = LatLng(28.6139, 77.2090); // New Delhi

  @override
  void initState() {
    super.initState();
    if (widget.initialLatitude != null && widget.initialLongitude != null) {
      _selectedLocation = LatLng(
        widget.initialLatitude!,
        widget.initialLongitude!,
      );
    } else {
      _selectedLocation = defaultLocation;
    }
    _getAddressFromLatLng(_selectedLocation!);
  }

  Future<void> _fetchSuggestions(String query) async {
    if (query.length < 3) {
      setState(() => _searchSuggestions = []);
      return;
    }

    final url = Uri.parse(
      'https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(query)}&format=json&addressdetails=1&limit=5',
    );

    try {
      final response = await http.get(url, headers: {
        'User-Agent': 'KrishiAI-Agritech-App (krishiai-support@example.com)'
      });

      if (response.statusCode == 200) {
        final List data = json.decode(response.body);

        setState(() {
          _searchSuggestions = data.map<Map<String, dynamic>>((item) {
            return {
              'display_name': item['display_name'],
              'lat': item['lat'],
              'lon': item['lon'],
            };
          }).toList();
        });
      }
    } catch (e) {
      debugPrint("Suggestion error: $e");
    }
  }

  void _onSearchChanged(String text) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _fetchSuggestions(text);
    });
  }

  Future<void> _getAddressFromLatLng(LatLng position) async {
    setState(() => _isLoadingAddress = true);
    try {
      final placemarks = await Geocoding().placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        setState(() {
          _selectedAddress =
              "${place.locality ?? place.subAdministrativeArea ?? ''}, ${place.administrativeArea ?? ''}, ${place.country ?? ''}";
        });
      }
    } catch (e) {
      setState(() {
        _selectedAddress = "Coordinates: ${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}";
      });
    } finally {
      setState(() => _isLoadingAddress = false);
    }
  }

  void _onMapTapped(TapPosition tapPosition, LatLng position) {
    setState(() {
      _selectedLocation = position;
      _searchSuggestions = [];
    });
    _getAddressFromLatLng(position);
  }

  Future<void> _getCurrentLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _showToast("Location services are disabled", AppColors.accentRed);
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _showToast("Location permission denied", AppColors.accentRed);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _showToast("Location permanently denied. Please enable in settings.", AppColors.accentRed);
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final currentLocation = LatLng(position.latitude, position.longitude);

      setState(() {
        _selectedLocation = currentLocation;
        _searchSuggestions = [];
      });

      _mapController.move(currentLocation, 15.0);
      _getAddressFromLatLng(currentLocation);
      _showToast("Current location detected!", AppColors.primary);
    } catch (e) {
      _showToast("Error getting location: $e", AppColors.accentRed);
    }
  }

  void _showToast(String msg, Color bg) {
    Fluttertoast.showToast(
      msg: msg,
      backgroundColor: bg,
      textColor: Colors.white,
    );
  }

  Future<void> _confirmLocation() async {
    if (_selectedLocation == null) {
      _showToast("Please select a farm location first", AppColors.accentRed);
      return;
    }

    setState(() => _isConfirming = true);

    try {
      final placemarks = await Geocoding().placemarkFromCoordinates(
        _selectedLocation!.latitude,
        _selectedLocation!.longitude,
      );

      if (placemarks.isNotEmpty) {
        final place = placemarks.first;

        if (!mounted) return;
        Navigator.pop(context, {
          'latitude': _selectedLocation!.latitude,
          'longitude': _selectedLocation!.longitude,
          'country': place.country ?? '',
          'state': place.administrativeArea ?? '',
          'city': place.locality?.isNotEmpty == true ? place.locality : (place.subAdministrativeArea ?? ''),
          'address': _selectedAddress ?? '',
        });
      } else {
        if (!mounted) return;
        Navigator.pop(context, {
          'latitude': _selectedLocation!.latitude,
          'longitude': _selectedLocation!.longitude,
          'country': 'India',
          'state': '',
          'city': 'Farm Location',
          'address': _selectedAddress ?? '',
        });
      }
    } catch (e) {
      _showToast("Error confirming location: $e", AppColors.accentRed);
    } finally {
      if (mounted) setState(() => _isConfirming = false);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          "Select Farm Location",
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _selectedLocation ?? defaultLocation,
              initialZoom: 14.0,
              onTap: _onMapTapped,
              maxZoom: 18.0,
              minZoom: 3.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.krishiai',
                maxZoom: 19,
              ),
              if (_selectedLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _selectedLocation!,
                      width: 46,
                      height: 46,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.25),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.location_on_rounded, color: Colors.white, size: 26),
                      ),
                    ),
                  ],
                ),
            ],
          ),

          // Search Bar & Address Card
          Positioned(
            top: 14,
            left: 16,
            right: 16,
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    decoration: InputDecoration(
                      hintText: "Search village, city, district...",
                      prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchSuggestions = []);
                              },
                            )
                          : null,
                    ),
                  ),
                ),

                if (_searchSuggestions.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    constraints: const BoxConstraints(maxHeight: 180),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _searchSuggestions.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final suggestion = _searchSuggestions[index];
                        return ListTile(
                          dense: true,
                          leading: const Icon(Icons.location_city_rounded, size: 18, color: AppColors.primary),
                          title: Text(
                            suggestion['display_name'],
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(fontSize: 12),
                          ),
                          onTap: () {
                            FocusScope.of(context).unfocus();
                            _searchController.text = suggestion['display_name'];
                            final lat = double.parse(suggestion['lat']);
                            final lon = double.parse(suggestion['lon']);
                            final tappedLocation = LatLng(lat, lon);

                            setState(() {
                              _selectedLocation = tappedLocation;
                              _searchSuggestions.clear();
                            });

                            _mapController.move(tappedLocation, 15);
                            _getAddressFromLatLng(tappedLocation);
                          },
                        );
                      },
                    ),
                  ),

                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.place_rounded, color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _isLoadingAddress
                            ? const Text("Resolving address...", style: TextStyle(fontSize: 12, color: AppColors.textMuted))
                            : Text(
                                _selectedAddress ?? "Tap on map to pin farm location",
                                style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500),
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Bottom Action Buttons
          Positioned(
            bottom: 20,
            left: 16,
            right: 16,
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _getCurrentLocation,
                    icon: const Icon(Icons.my_location_rounded, size: 18),
                    label: const Text("Use Device GPS"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryDark,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: (_selectedLocation != null && !_isConfirming) ? _confirmLocation : null,
                    icon: _isConfirming
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.check_circle_rounded),
                    label: Text(
                      _isConfirming ? "Saving Location..." : "Confirm Farm Location",
                      style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accentGreen,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
