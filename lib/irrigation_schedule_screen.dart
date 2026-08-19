import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/agri_card.dart';
import 'repositories/user_repository.dart';
import 'services/irrigation_service.dart';
import 'profile_page.dart';

class IrrigationScheduleScreen extends StatefulWidget {
  const IrrigationScheduleScreen({super.key});

  @override
  State<IrrigationScheduleScreen> createState() => _IrrigationScheduleScreenState();
}

class _IrrigationScheduleScreenState extends State<IrrigationScheduleScreen> {
  final UserRepository _userRepo = UserRepository();
  final IrrigationService _irrigationService = IrrigationService();

  Map<String, dynamic>? _irrigationData;
  bool _isLoading = true;
  String? _errorMessage;

  String _selectedCropType = 'Wheat';
  String _selectedCropStage = 'Vegetative';
  String _selectedSoilType = 'Loam';
  double? _latitude;
  double? _longitude;

  final List<String> _cropTypes = [
    'Wheat', 'Rice', 'Tomato', 'Maize', 'Cotton', 'Potato', 'Soybean', 'Sugarcane', 'Barley', 'Chickpea'
  ];
  final List<String> _cropStages = [
    'Seedling', 'Vegetative', 'Flowering', 'Harvesting'
  ];
  final List<String> _soilTypes = [
    'Loam', 'Sandy', 'Clay', 'Silt', 'Peat'
  ];

  @override
  void initState() {
    super.initState();
    _initUserDataAndFetch();
  }

  Future<void> _initUserDataAndFetch({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final profile = await _userRepo.getUserProfile(forceRefresh: forceRefresh);
      if (profile == null) {
        throw Exception("Farmer profile not found. Please log in again.");
      }

      if (profile.latitude == null || profile.longitude == null) {
        throw Exception("Farm coordinates are not set. Please set your farm location in your profile.");
      }

      _latitude = profile.latitude;
      _longitude = profile.longitude;

      if (profile.cropType != null && profile.cropType!.isNotEmpty) {
        final match = _findMatching(profile.cropType, _cropTypes);
        if (match != null) _selectedCropType = match;
      }

      if (profile.cropStage != null && profile.cropStage!.isNotEmpty) {
        final match = _findMatching(profile.cropStage, _cropStages);
        if (match != null) _selectedCropStage = match;
      }

      if (profile.soilType != null && profile.soilType!.isNotEmpty) {
        final match = _findMatching(profile.soilType, _soilTypes);
        if (match != null) _selectedSoilType = match;
      }

      await _fetchPrediction();
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceAll("Exception: ", "");
          _isLoading = false;
        });
      }
    }
  }

  String? _findMatching(String? raw, List<String> options) {
    if (raw == null) return null;
    final r = raw.trim().toLowerCase();
    for (var opt in options) {
      if (opt.toLowerCase() == r || opt.toLowerCase().contains(r) || r.contains(opt.toLowerCase())) {
        return opt;
      }
    }
    return null;
  }

  Future<void> _fetchPrediction() async {
    if (_latitude == null || _longitude == null) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _irrigationService.predictIrrigationSchedule(
        latitude: _latitude!,
        longitude: _longitude!,
        cropType: _selectedCropType.toLowerCase(),
        cropStage: _selectedCropStage.toLowerCase(),
        soilType: _selectedSoilType.toLowerCase(),
      );

      await _userRepo.savePredictionHistory('irrigation', result.toJson());

      if (mounted) {
        setState(() {
          _irrigationData = result.toJson();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceAll("Exception: ", "");
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          "Precision Irrigation",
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
            tooltip: "Recalculate Schedule",
            icon: const Icon(Icons.refresh_rounded, size: 24),
            onPressed: () => _fetchPrediction(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _initUserDataAndFetch(forceRefresh: true),
        color: AppColors.primary,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _irrigationData == null) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(strokeWidth: 3, color: AppColors.primary),
            SizedBox(height: 16),
            Text("Computing optimal irrigation schedule...", style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      );
    }

    if (_errorMessage != null && _irrigationData == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.accentRed.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.water_damage_rounded, size: 48, color: AppColors.accentRed),
              ),
              const SizedBox(height: 16),
              Text(
                "Irrigation Computation Error",
                style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  if (_errorMessage!.contains("coordinates") || _errorMessage!.contains("location")) {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => ProfileScreen()))
                        .then((_) => _initUserDataAndFetch(forceRefresh: true));
                  } else {
                    _fetchPrediction();
                  }
                },
                icon: const Icon(Icons.refresh_rounded),
                label: const Text("Resolve & Retry"),
              ),
            ],
          ),
        ),
      );
    }

    final data = _irrigationData ?? {};
    final nextDate = data['next_irrigation'] ?? 'Tomorrow';
    final interval = data['interval_days'] ?? 3;
    final waterNeeded = (data['predicted_water_mm_d'] as num?)?.toDouble() ?? 4.5;
    final rainfall = (data['rainfall_mm_1h'] as num?)?.toDouble() ?? 0.0;
    final wind = (data['wind_speed_m_s'] as num?)?.toDouble() ?? 2.1;
    final solar = (data['solar_radiation_MJ_m2'] as num?)?.toDouble() ?? 18.0;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Next Irrigation Hero Card
          _buildScheduleHeroCard(nextDate, interval, waterNeeded),
          const SizedBox(height: 20),

          // Interactive Crop & Soil Parameters
          const AgriSectionHeader(
            title: "Crop & Soil Configuration",
            subtitle: "Select your target crop & stage for live schedule calculation",
          ),
          const SizedBox(height: 10),
          _buildParameterSelectorCard(),
          const SizedBox(height: 24),

          // Environmental Metrics Row
          const AgriSectionHeader(
            title: "Agro-Climatic Measurements",
            subtitle: "Sensor data influencing evapotranspiration rate",
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildMetricGauge("Rainfall", rainfall, "mm", (rainfall / 20).clamp(0.0, 1.0), AppColors.accentBlue),
              const SizedBox(width: 10),
              _buildMetricGauge("Wind Speed", wind, "m/s", (wind / 12).clamp(0.0, 1.0), AppColors.accentGreen),
              const SizedBox(width: 10),
              _buildMetricGauge("Solar Rad.", solar, "MJ/m²", (solar / 30).clamp(0.0, 1.0), AppColors.accentAmber),
            ],
          ),
          const SizedBox(height: 24),

          // Details summary card
          const AgriSectionHeader(
            title: "Summary & Diagnostics",
            subtitle: "Computed field telemetry",
          ),
          const SizedBox(height: 10),
          _buildCropProfileCard(data),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildScheduleHeroCard(dynamic nextDate, dynamic interval, double waterNeeded) {
    return AgriCard(
      gradient: AppColors.primaryGradient,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.schedule_rounded, color: Colors.white, size: 18),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        "Watering Schedule",
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              AgriStatusBadge(
                label: "Every $interval Days",
                color: Colors.white,
                isFilled: true,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "$nextDate",
                      style: GoogleFonts.outfit(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Target Volume: ${waterNeeded.toStringAsFixed(1)} mm/day",
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.water_drop_rounded, size: 32, color: Colors.white),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildParameterSelectorCard() {
    return AgriCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.grass_rounded, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text("Crop Species", style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600)),
              ),
              DropdownButton<String>(
                value: _selectedCropType,
                underline: const SizedBox.shrink(),
                icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.primary),
                items: _cropTypes.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _selectedCropType = v);
                    _fetchPrediction();
                  }
                },
              ),
            ],
          ),
          const Divider(height: 18),
          Row(
            children: [
              const Icon(Icons.nature_rounded, size: 18, color: AppColors.accentGreen),
              const SizedBox(width: 8),
              Expanded(
                child: Text("Growth Stage", style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600)),
              ),
              DropdownButton<String>(
                value: _selectedCropStage,
                underline: const SizedBox.shrink(),
                icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.accentGreen),
                items: _cropStages.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _selectedCropStage = v);
                    _fetchPrediction();
                  }
                },
              ),
            ],
          ),
          const Divider(height: 18),
          Row(
            children: [
              const Icon(Icons.landscape_rounded, size: 18, color: AppColors.accentAmber),
              const SizedBox(width: 8),
              Expanded(
                child: Text("Soil Type", style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600)),
              ),
              DropdownButton<String>(
                value: _selectedSoilType,
                underline: const SizedBox.shrink(),
                icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.accentAmber),
                items: _soilTypes.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _selectedSoilType = v);
                    _fetchPrediction();
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricGauge(String label, double value, String unit, double percent, Color color) {
    return Expanded(
      child: AgriCard(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(
          children: [
            CircularPercentIndicator(
              radius: 26.0,
              lineWidth: 5.0,
              percent: percent,
              center: Text(
                value.toStringAsFixed(1),
                style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.bold),
              ),
              progressColor: color,
              backgroundColor: AppColors.borderLight,
              circularStrokeCap: CircularStrokeCap.round,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              unit,
              style: GoogleFonts.inter(fontSize: 10, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCropProfileCard(Map<String, dynamic> data) {
    return AgriCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          _buildInfoRow("Active Crop", _selectedCropType, Icons.grass_rounded),
          const Divider(height: 20),
          _buildInfoRow("Active Stage", _selectedCropStage, Icons.nature_rounded),
          const Divider(height: 20),
          _buildInfoRow("Soil Classification", _selectedSoilType, Icons.landscape_rounded),
          const Divider(height: 20),
          _buildInfoRow("Air Humidity", "${data['humidity_%'] ?? 60}%", Icons.water_drop_outlined),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
      ],
    );
  }
}
