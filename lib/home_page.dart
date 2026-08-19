import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'alert_system.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/agri_card.dart';
import 'models/user_profile_model.dart';
import 'models/weather_model.dart';
import 'plant_diagnosis_screen.dart';
import 'profile_page.dart';
import 'repositories/user_repository.dart';
import 'services/server_warmup_service.dart';
import 'services/weather_service.dart';
import 'soil_moisture_screen.dart';
import 'irrigation_schedule_screen.dart';
import 'weather.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final WeatherService _weatherService = WeatherService();
  final UserRepository _userRepo = UserRepository();

  UserProfileModel? _profile;
  WeatherModel? _weatherData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
    // Warm up Render backend APIs in the background as soon as dashboard loads
    ServerWarmupService().warmupAllServers();
  }

  Future<void> _loadDashboardData({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final profile = await _userRepo.getUserProfile(forceRefresh: forceRefresh);
      _profile = profile;

      if (profile != null && profile.city != null && profile.city!.isNotEmpty) {
        try {
          _weatherData = await _weatherService.fetchWeatherByCity(profile.city!);
        } catch (e) {
          debugPrint("Weather fetch error: $e");
        }
      }
    } catch (e) {
      debugPrint("Dashboard load error: $e");
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _loadDashboardData(forceRefresh: true),
          color: AppColors.primary,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 18),
                _buildWeatherHeroCard(),
                const SizedBox(height: 20),
                _buildQuickActionGrid(),
                const SizedBox(height: 20),
                _buildAdvisorySection(),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final name = (_profile?.name.isNotEmpty ?? false) ? _profile!.name : 'Farmer';
    final crop = (_profile?.cropType?.isNotEmpty ?? false) ? _profile!.cropType! : 'General Crop';
    final location = (_profile?.city?.isNotEmpty ?? false) ? '${_profile!.city}, ${_profile!.country ?? ''}' : null;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    "Hello, $name",
                    style: GoogleFonts.outfit(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text("🌱", style: TextStyle(fontSize: 18)),
                ],
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AgriStatusBadge(
                    label: crop.toUpperCase(),
                    color: AppColors.primary,
                    icon: Icons.grass,
                  ),
                  if (location != null)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.location_on, size: 13, color: AppColors.textMuted),
                        const SizedBox(width: 2),
                        Text(
                          location,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ProfileScreen()),
              ).then((_) => _loadDashboardData(forceRefresh: true));
            },
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 1.5),
              ),
              child: const Center(
                child: Icon(Icons.person, color: AppColors.primary, size: 24),
              ),
            ),
          ),
        ],
      );
    }

  Widget _buildWeatherHeroCard() {
    if (_isLoading) {
      return AgriCard(
        padding: const EdgeInsets.all(24),
        child: const Center(
          child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.primary),
        ),
      );
    }

    if (_profile?.city == null || _profile!.city!.isEmpty) {
      return AgriCard(
        backgroundColor: const Color(0xFFEFF6FF),
        border: Border.all(color: const Color(0xFFBFDBFE)),
        padding: const EdgeInsets.all(18),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ProfileScreen()),
          ).then((_) => _loadDashboardData(forceRefresh: true));
        },
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.accentBlue.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.add_location_alt_rounded, color: AppColors.accentBlue, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Set Farm Location",
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "Enable live agro-weather, rain forecasting & soil AI",
                    style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.accentBlue),
          ],
        ),
      );
    }

    final temp = _weatherData?.temperature.round() ?? '--';
    final condition = _weatherData?.description.toUpperCase() ?? 'WEATHER DATA UNAVAILABLE';
    final humidity = _weatherData?.humidity ?? '--';
    final wind = _weatherData?.windSpeed.round() ?? '--';
    final icon = _weatherData?.icon ?? '01d';

    return AgriCard(
      gradient: AppColors.weatherGradient,
      border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      padding: const EdgeInsets.all(20),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const WeatherPage()),
        );
      },
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.wb_sunny_rounded, color: Colors.amber, size: 18),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        "Live Farm Conditions",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Forecast",
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 11),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "$temp°C",
                    style: GoogleFonts.outfit(
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    condition,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.9),
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              Image.asset(
                "assets/weather/$icon.png",
                height: 64,
                width: 64,
                errorBuilder: (_, __, ___) => const Icon(Icons.wb_cloudy, size: 54, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Expanded(child: _buildWeatherMiniMetric(Icons.water_drop_outlined, "Humidity", "$humidity%")),
                Container(width: 1, height: 18, margin: const EdgeInsets.symmetric(horizontal: 4), color: Colors.white.withValues(alpha: 0.3)),
                Expanded(child: _buildWeatherMiniMetric(Icons.air, "Wind", "$wind km/h")),
                Container(width: 1, height: 18, margin: const EdgeInsets.symmetric(horizontal: 4), color: Colors.white.withValues(alpha: 0.3)),
                Expanded(child: _buildWeatherMiniMetric(Icons.landscape_outlined, "City", _profile?.city ?? 'Local')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeatherMiniMetric(IconData icon, String label, String val) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 13, color: Colors.white),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            "$label: $val",
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AgriSectionHeader(
          title: "Precision Farming Tools",
          subtitle: "AI-driven irrigation, soil monitoring & disease diagnosis",
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.98,
          children: [
            _buildFeatureCard(
              title: "Soil Moisture AI",
              description: "Predict soil hydration & water deficit",
              icon: Icons.water,
              accentColor: AppColors.accentPurple,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SoilMoistureScreen()),
              ),
            ),
            _buildFeatureCard(
              title: "Irrigation Schedule",
              description: "Calculate optimal watering interval",
              icon: Icons.water_drop_rounded,
              accentColor: AppColors.accentBlue,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const IrrigationScheduleScreen()),
              ),
            ),
            _buildFeatureCard(
              title: "Plant Doctor AI",
              description: "Instant leaf scan & disease cure",
              icon: Icons.psychology_rounded,
              accentColor: AppColors.accentGreen,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PlantDiagnosisScreen()),
              ),
            ),
            _buildFeatureCard(
              title: "System Alerts",
              description: "Weather warnings & frost/heat risk",
              icon: Icons.notifications_active_rounded,
              accentColor: AppColors.accentAmber,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AlertSystemScreen()),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFeatureCard({
    required String title,
    required String description,
    required IconData icon,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return AgriCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accentColor, size: 20),
              ),
              Icon(Icons.arrow_forward_rounded, size: 15, color: AppColors.textMuted),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAdvisorySection() {
    return AgriCard(
      backgroundColor: const Color(0xFFF0FDF4),
      border: Border.all(color: const Color(0xFFBBF7D0)),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.accentGreen.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.lightbulb_rounded, color: AppColors.accentGreen, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Smart Irrigation Tip",
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF166534),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  "Watering during early morning (6:00 - 8:00 AM) reduces evaporative water loss by up to 35% compared to midday.",
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: const Color(0xFF15803D),
                    height: 1.35,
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
