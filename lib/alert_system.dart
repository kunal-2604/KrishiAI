import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/agri_card.dart';
import 'repositories/user_repository.dart';

class AlertSystemScreen extends StatefulWidget {
  const AlertSystemScreen({super.key});

  @override
  State<AlertSystemScreen> createState() => _AlertSystemScreenState();
}

class _AlertSystemScreenState extends State<AlertSystemScreen> with SingleTickerProviderStateMixin {
  final UserRepository _userRepo = UserRepository();

  Map<String, dynamic>? _irrigationData;
  bool _isLoading = true;
  String? _errorMessage;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
    _fetchAndPredict();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _fetchAndPredict() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final profile = await _userRepo.getUserProfile();
      if (profile == null) {
        throw Exception("Farmer profile not found.");
      }

      if (profile.latitude == null || profile.longitude == null) {
        throw Exception("Farm coordinates are not set in profile.");
      }

      final response = await http.post(
        Uri.parse('${AppConfig.irrigationApiUrl}/predict'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          "lat": profile.latitude.toString(),
          "lon": profile.longitude.toString(),
          "crop_type": (profile.cropType ?? "wheat").toLowerCase(),
          "crop_stage": (profile.cropStage ?? "vegetative").toLowerCase(),
          "soil_type": (profile.soilType ?? "loamy").toLowerCase(),
        },
      );

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body) as Map<String, dynamic>;

        if (mounted) {
          setState(() {
            _irrigationData = result;
            _isLoading = false;
          });
          _animController.forward(from: 0.0);
        }
      } else {
        throw Exception("Server responded with error (${response.statusCode}): ${response.body}");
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

  List<AlertItem> _generateAlerts(Map<String, dynamic> data) {
    final List<AlertItem> alerts = [];

    final double rainfall = (data['rainfall_mm_1h'] as num?)?.toDouble() ?? 0.0;
    final double wind = (data['wind_speed_m_s'] as num?)?.toDouble() ?? 0.0;
    final double temp = (data['temperature_Â°C'] as num?)?.toDouble() ?? 0.0;
    final double humidity = (data['humidity_%'] as num?)?.toDouble() ?? 0.0;

    // Critical Alerts
    if (rainfall > 10) {
      alerts.add(AlertItem(
        icon: Icons.thunderstorm_rounded,
        title: "Heavy Rainfall Advisory",
        message: "Excess precipitation forecast (${rainfall.toStringAsFixed(1)} mm/h). Postpone surface irrigation to prevent root hypoxia and runoff.",
        severity: AlertSeverity.critical,
        action: "Delay irrigation cycle",
      ));
    }

    if (wind > 15) {
      alerts.add(AlertItem(
        icon: Icons.air_rounded,
        title: "High Wind Hazard",
        message: "Strong field gusts (${wind.toStringAsFixed(1)} m/s) will cause drift and uneven droplet distribution in sprinkler systems.",
        severity: AlertSeverity.critical,
        action: "Pause overhead spray systems",
      ));
    }

    if (temp > 35) {
      alerts.add(AlertItem(
        icon: Icons.whatshot_rounded,
        title: "Thermal Plant Stress",
        message: "Ambient temperature ($temp°C) exceeds optimal threshold. Rapid soil moisture depletion expected.",
        severity: AlertSeverity.warning,
        action: "Shorten irrigation interval",
      ));
    }

    if (humidity < 30) {
      alerts.add(AlertItem(
        icon: Icons.water_drop_outlined,
        title: "Low Relative Humidity",
        message: "Dry air ($humidity%) elevates vapor pressure deficit (VPD). Closely inspect topsoil moisture.",
        severity: AlertSeverity.warning,
        action: "Monitor soil moisture sensor",
      ));
    }

    if (rainfall == 0 && alerts.isEmpty) {
      alerts.add(AlertItem(
        icon: Icons.wb_sunny_rounded,
        title: "Optimal Weather Conditions",
        message: "Normal agro-climatic conditions. Follow standard scheduled irrigation guidelines.",
        severity: AlertSeverity.info,
        action: "Maintain regular schedule",
      ));
    }

    return alerts;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          "System Alerts & Warnings",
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
            icon: const Icon(Icons.refresh_rounded, size: 24),
            onPressed: _fetchAndPredict,
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(strokeWidth: 3, color: AppColors.primary),
            SizedBox(height: 16),
            Text("Analyzing environmental hazards...", style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: AppColors.accentRed),
              const SizedBox(height: 16),
              Text(
                "Unable to Evaluate Alerts",
                style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(_errorMessage!, textAlign: TextAlign.center, style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary)),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _fetchAndPredict,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text("Retry"),
              ),
            ],
          ),
        ),
      );
    }

    if (_irrigationData == null) {
      return const Center(child: Text("No alert data available"));
    }

    final alerts = _generateAlerts(_irrigationData!);

    return FadeTransition(
      opacity: _fadeAnim,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSummaryRow(alerts),
            const SizedBox(height: 20),
            const AgriSectionHeader(title: "Active Advisories"),
            const SizedBox(height: 8),
            ...alerts.map((alert) => _buildAlertCard(alert)),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(List<AlertItem> alerts) {
    final critical = alerts.where((a) => a.severity == AlertSeverity.critical).length;
    final warning = alerts.where((a) => a.severity == AlertSeverity.warning).length;
    final info = alerts.where((a) => a.severity == AlertSeverity.info).length;

    return AgriCard(
      padding: const EdgeInsets.all(18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildSummaryChip("Critical", critical, AppColors.accentRed),
          _buildSummaryChip("Warning", warning, AppColors.accentAmber),
          _buildSummaryChip("Normal", info, AppColors.accentGreen),
        ],
      ),
    );
  }

  Widget _buildSummaryChip(String label, int count, Color color) {
    return Column(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            shape: BoxShape.circle,
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Center(
            child: Text(
              "$count",
              style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: color),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildAlertCard(AlertItem alert) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      child: AgriCard(
        backgroundColor: alert.color.withValues(alpha: 0.04),
        border: Border.all(color: alert.color.withValues(alpha: 0.25)),
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: alert.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(alert.icon, color: alert.color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        alert.title,
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        alert.severity.name.toUpperCase(),
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: alert.color,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              alert.message,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: alert.color.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  Icon(Icons.lightbulb_outline_rounded, size: 16, color: alert.color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "Action: ${alert.action}",
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: alert.color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum AlertSeverity { critical, warning, info }

class AlertItem {
  final IconData icon;
  final String title;
  final String message;
  final AlertSeverity severity;
  final String action;

  AlertItem({
    required this.icon,
    required this.title,
    required this.message,
    required this.severity,
    required this.action,
  });

  Color get color {
    switch (severity) {
      case AlertSeverity.critical:
        return AppColors.accentRed;
      case AlertSeverity.warning:
        return AppColors.accentAmber;
      case AlertSeverity.info:
        return AppColors.accentGreen;
    }
  }
}
