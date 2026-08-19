import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/agri_card.dart';
import 'models/soil_moisture_model.dart';
import 'repositories/user_repository.dart';
import 'services/soil_moisture_service.dart';

class SoilMoistureScreen extends StatefulWidget {
  const SoilMoistureScreen({super.key});

  @override
  State<SoilMoistureScreen> createState() => _SoilMoistureScreenState();
}

class _SoilMoistureScreenState extends State<SoilMoistureScreen> with SingleTickerProviderStateMixin {
  final SoilMoistureService _soilMoistureService = SoilMoistureService();
  final UserRepository _userRepo = UserRepository();

  bool _isLoading = true;
  bool _isPredicting = false;
  String? _errorMessage;

  String _selectedCropType = 'wheat';
  String _selectedSoilType = 'loam';
  double _temperature = 25.0;
  double _humidity = 60.0;
  double _daysSinceWatering = 3.0;

  final List<String> _cropTypes = [
    'wheat', 'rice', 'maize', 'corn', 'cotton', 'soybean',
    'potato', 'tomato', 'sugarcane', 'sunflower',
    'barley', 'chickpea', 'groundnut', 'millet', 'sorghum',
  ];

  final List<String> _soilTypes = [
    'clay', 'loam', 'sandy loam', 'sandy', 'silt',
    'peat', 'clay loam', 'silt loam',
  ];

  double _predictedMoisture = 0.0;
  String _badgeEmoji = '';
  String _badgeLabel = 'Analyzing';
  String _badgeDescription = '';
  Color _statusColor = AppColors.primary;
  String _recommendation = '';
  String _altRecommendation = '';
  int _nextCheckHours = 24;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
    _initUserDataAndPredict();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _initUserDataAndPredict() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final profile = await _userRepo.getUserProfile();
      if (profile != null) {
        if (profile.cropType != null && _cropTypes.contains(profile.cropType!.toLowerCase())) {
          _selectedCropType = profile.cropType!.toLowerCase();
        }
        if (profile.soilType != null && _soilTypes.contains(profile.soilType!.toLowerCase())) {
          _selectedSoilType = profile.soilType!.toLowerCase();
        }
      }
    } catch (_) {}

    if (mounted) {
      await _runPrediction();
      setState(() => _isLoading = false);
    }
  }

  Future<void> _runPrediction() async {
    if (!mounted) return;
    setState(() {
      _isPredicting = true;
      _errorMessage = null;
    });

    try {
      final request = SoilPredictionRequest(
        cropType: _selectedCropType,
        soilType: _selectedSoilType,
        temperature: _temperature,
        humidity: _humidity,
        daysSinceWatering: _daysSinceWatering,
      );

      final response = await _soilMoistureService.predictSoilMoisture(request);
      if (!mounted) return;

      setState(() {
        _predictedMoisture = response.moisturePct;
        _badgeEmoji = response.badgeEmoji;
        _badgeLabel = response.badgeLabel;
        _badgeDescription = response.badgeDescription;
        _statusColor = _parseColor(response.hexColor);
        _recommendation = response.recommendation;
        _altRecommendation = response.altRecommendation;
        _nextCheckHours = response.nextCheckHours;
      });
      _animController.forward(from: 0.0);
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = '$e');
      }
    } finally {
      if (mounted) setState(() => _isPredicting = false);
    }
  }

  Color _parseColor(String hex) {
    try {
      return Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
    } catch (_) {
      return AppColors.primary;
    }
  }

  String _formatName(String raw) => raw.isEmpty
      ? raw
      : raw[0].toUpperCase() + raw.substring(1).replaceAll('_', ' ');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          "Soil Moisture AI",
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
            tooltip: "Recalculate Moisture",
            icon: const Icon(Icons.refresh_rounded, size: 24),
            onPressed: _isPredicting ? null : _runPrediction,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.primary),
            )
          : SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: FadeTransition(
                opacity: _fadeAnim,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_errorMessage != null) _buildErrorBanner(),

                    // Gauge Card
                    _buildGaugeCard(),
                    const SizedBox(height: 18),

                    // Recommendation Card
                    if (_recommendation.isNotEmpty) _buildRecommendationCard(),
                    const SizedBox(height: 20),

                    // Interactive Inputs Card
                    _buildParameterCard(),
                    const SizedBox(height: 24),

                    // Predict Action Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _isPredicting ? null : _runPrediction,
                        icon: _isPredicting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.psychology_outlined),
                        label: Text(
                          _isPredicting ? "Analyzing Sensor Data..." : "Run AI Moisture Prediction",
                          style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildErrorBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.accentRed.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.accentRed.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.accentRed, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _errorMessage!,
              style: GoogleFonts.inter(fontSize: 12, color: AppColors.accentRed),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGaugeCard() {
    final pct = (_predictedMoisture / 100).clamp(0.0, 1.0);

    return AgriCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  "Predicted Soil Hydration",
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
              ),
              const SizedBox(width: 6),
              AgriStatusBadge(
                label: "Check in ${_nextCheckHours}h",
                color: AppColors.primary,
                icon: Icons.timer_outlined,
              ),
            ],
          ),
          const SizedBox(height: 24),
          CircularPercentIndicator(
            radius: 85.0,
            lineWidth: 14.0,
            animation: true,
            animationDuration: 1000,
            percent: pct,
            center: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "${_predictedMoisture.toStringAsFixed(1)}%",
                  style: GoogleFonts.outfit(
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  "Soil Moisture",
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            circularStrokeCap: CircularStrokeCap.round,
            progressColor: _statusColor,
            backgroundColor: AppColors.borderLight,
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: _statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _statusColor.withValues(alpha: 0.25)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_badgeEmoji.isNotEmpty) ...[
                  Text(_badgeEmoji, style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 6),
                ],
                Text(
                  _badgeLabel.toUpperCase(),
                  style: GoogleFonts.outfit(
                    color: _statusColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
          if (_badgeDescription.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              _badgeDescription,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRecommendationCard() {
    return AgriCard(
      backgroundColor: const Color(0xFFF0FDF4),
      border: Border.all(color: const Color(0xFFBBF7D0)),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle_outline_rounded, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                "Irrigation Advisory",
                style: GoogleFonts.outfit(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _recommendation,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: AppColors.textPrimary,
              height: 1.45,
            ),
          ),
          if (_altRecommendation.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Divider(color: Color(0xFFDCFCE7)),
            const SizedBox(height: 6),
            Text(
              _altRecommendation,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: AppColors.textSecondary,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildParameterCard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AgriSectionHeader(
          title: "Farm Parameters",
          subtitle: "Adjust crop, soil, and watering interval",
        ),
        const SizedBox(height: 8),
        AgriCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(Icons.grass_rounded, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text("Crop Type", style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                  DropdownButton<String>(
                    value: _selectedCropType,
                    underline: const SizedBox.shrink(),
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.primary),
                    items: _cropTypes.map((c) => DropdownMenuItem(value: c, child: Text(_formatName(c)))).toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() => _selectedCropType = v);
                        _runPrediction();
                      }
                    },
                  ),
                ],
              ),
              const Divider(height: 20),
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
                    items: _soilTypes.map((s) => DropdownMenuItem(value: s, child: Text(_formatName(s)))).toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() => _selectedSoilType = v);
                        _runPrediction();
                      }
                    },
                  ),
                ],
              ),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Days Since Watering",
                    style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    "${_daysSinceWatering.toStringAsFixed(0)} days",
                    style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                ],
              ),
              Slider(
                value: _daysSinceWatering,
                min: 0.0,
                max: 30.0,
                divisions: 30,
                activeColor: AppColors.primary,
                inactiveColor: AppColors.border,
                onChanged: (v) => setState(() => _daysSinceWatering = v),
                onChangeEnd: (_) => _runPrediction(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
