import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/agri_card.dart';
import 'models/weather_model.dart';
import 'repositories/user_repository.dart';
import 'services/weather_service.dart';
import 'profile_page.dart';

class WeatherPage extends StatefulWidget {
  const WeatherPage({super.key});

  @override
  State<WeatherPage> createState() => _WeatherPageState();
}

class _WeatherPageState extends State<WeatherPage> {
  final WeatherService _weatherService = WeatherService();
  final UserRepository _userRepo = UserRepository();

  String? _city;
  FullAgriWeatherBundle? _weatherBundle;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchWeatherData();
  }

  Future<void> _fetchWeatherData({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final profile = await _userRepo.getUserProfile(forceRefresh: forceRefresh);
      if (profile == null || profile.city == null || profile.city!.isEmpty) {
        throw Exception("Farm location not set. Please set your city in your Farm Profile.");
      }

      _city = profile.city;
      final bundle = await _weatherService.fetchFullAgriWeather(_city!);

      if (mounted) {
        setState(() {
          _weatherBundle = bundle;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString().replaceAll("Exception: ", "");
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
          "Agro-Weather Forecast",
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: AppColors.textPrimary,
          ),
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
            onPressed: () => _fetchWeatherData(forceRefresh: true),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _fetchWeatherData(forceRefresh: true),
        color: AppColors.primary,
        child: _buildBody(),
      ),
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
            Text("Loading agro-weather telemetry...", style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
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
                child: const Icon(Icons.cloud_off_rounded, size: 48, color: AppColors.accentRed),
              ),
              const SizedBox(height: 16),
              Text(
                "Weather Unavailable",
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
                  if (_city == null || _city!.isEmpty) {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => ProfileScreen()))
                        .then((_) => _fetchWeatherData(forceRefresh: true));
                  } else {
                    _fetchWeatherData(forceRefresh: true);
                  }
                },
                icon: Icon((_city == null || _city!.isEmpty) ? Icons.location_on : Icons.refresh),
                label: Text((_city == null || _city!.isEmpty) ? "Set Location" : "Retry"),
              ),
            ],
          ),
        ),
      );
    }

    final current = _weatherBundle!.current;
    final hourly = _weatherBundle!.hourly;
    final daily = _weatherBundle!.daily;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Current Weather Hero
          _buildCurrentHeroCard(current),
          const SizedBox(height: 20),

          // Weather Metrics Grid
          _buildMetricsRow(current),
          const SizedBox(height: 24),

          // Hourly Forecast Section
          if (hourly.isNotEmpty) ...[
            const AgriSectionHeader(
              title: "Next 24-Hour Forecast",
              subtitle: "Temperature & rain likelihood per hour",
            ),
            const SizedBox(height: 10),
            _buildHourlyList(hourly),
            const SizedBox(height: 24),
          ],

          // 7-Day Agricultural Forecast
          if (daily.isNotEmpty) ...[
            const AgriSectionHeader(
              title: "7-Day Farm Outlook",
              subtitle: "Daily high / low and atmospheric conditions",
            ),
            const SizedBox(height: 10),
            _buildDailyList(daily),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildCurrentHeroCard(WeatherModel current) {
    return AgriCard(
      gradient: AppColors.weatherGradient,
      border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.location_on_rounded, color: Colors.white, size: 18),
                  const SizedBox(width: 6),
                  Text(
                    _city ?? 'Current Farm',
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              AgriStatusBadge(
                label: "LIVE TELEMETRY",
                color: Colors.white,
                isFilled: true,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "${current.temperature.round()}°C",
                    style: GoogleFonts.outfit(
                      fontSize: 52,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    current.description.toUpperCase(),
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.9),
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "High: ${current.tempMax.round()}°C  •  Low: ${current.tempMin.round()}°C",
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
              Image.asset(
                "assets/weather/${current.icon}.png",
                height: 80,
                width: 80,
                errorBuilder: (_, __, ___) => const Icon(Icons.wb_cloudy, size: 70, color: Colors.white),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsRow(WeatherModel current) {
    return Row(
      children: [
        _buildMetricItem(Icons.water_drop_outlined, "Humidity", "${current.humidity}%", AppColors.accentBlue),
        const SizedBox(width: 10),
        _buildMetricItem(Icons.air_rounded, "Wind Speed", "${current.windSpeed.round()} km/h", AppColors.accentGreen),
        const SizedBox(width: 10),
        _buildMetricItem(Icons.cloud_outlined, "Clouds", "${current.clouds}%", AppColors.accentPurple),
      ],
    );
  }

  Widget _buildMetricItem(IconData icon, String label, String value, Color color) {
    return Expanded(
      child: AgriCard(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHourlyList(List<HourlyForecastItem> hourly) {
    return SizedBox(
      height: 124,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: hourly.length,
        itemBuilder: (context, index) {
          final item = hourly[index];
          return Container(
            width: 76,
            margin: const EdgeInsets.only(right: 10),
            child: AgriCard(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Text(
                    item.formattedHour,
                    style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textMuted),
                  ),
                  Image.asset(
                    "assets/weather/${item.icon}.png",
                    height: 32,
                    width: 32,
                    errorBuilder: (_, __, ___) => const Icon(Icons.wb_sunny, size: 24, color: Colors.amber),
                  ),
                  Text(
                    "${item.temperature.round()}°",
                    style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDailyList(List<DailyForecastItem> daily) {
    return AgriCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: daily.map((item) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 64,
                  child: Text(
                    item.dayName,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Image.asset(
                  "assets/weather/${item.icon}.png",
                  height: 28,
                  width: 28,
                  errorBuilder: (_, __, ___) => const Icon(Icons.cloud, size: 22, color: Colors.grey),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                Text(
                  "${item.maxTemp.round()}° / ${item.minTemp.round()}°",
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
