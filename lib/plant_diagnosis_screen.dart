import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/agri_card.dart';
import 'repositories/user_repository.dart';
import 'services/disease_diagnosis_service.dart';

class PlantDiagnosisScreen extends StatefulWidget {
  const PlantDiagnosisScreen({super.key});

  @override
  State<PlantDiagnosisScreen> createState() => _PlantDiagnosisScreenState();
}

class _PlantDiagnosisScreenState extends State<PlantDiagnosisScreen> with SingleTickerProviderStateMixin {
  final DiseaseDiagnosisService _diagnosisService = DiseaseDiagnosisService();
  final UserRepository _userRepo = UserRepository();

  File? _imageFile;
  String _selectedPlant = "Tomato";
  String _plantChoice = "Same";
  String? _userCropType;

  String _diagnosisResult = '';
  double _confidence = 0.0;
  String _errorMessage = '';
  bool _isLoading = false;

  final List<String> _plantOptions = ["Tomato", "Rice", "Wheat", "Cotton", "Maize", "Potato"];

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
    _fetchUserCrop();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _fetchUserCrop() async {
    try {
      final profile = await _userRepo.getUserProfile();
      if (profile != null && profile.cropType != null && profile.cropType!.isNotEmpty) {
        _userCropType = profile.cropType!;
        final capitalized = _capitalize(_userCropType!);
        if (_plantOptions.contains(capitalized)) {
          setState(() {
            _selectedPlant = capitalized;
          });
        }
      }
    } catch (_) {}
  }

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1).toLowerCase();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (picked != null) {
        setState(() {
          _imageFile = File(picked.path);
          _diagnosisResult = '';
          _confidence = 0.0;
          _errorMessage = '';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = "Image selection failed: $e";
      });
    }
  }

  Future<void> _diagnosePlant() async {
    if (_imageFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please snap a leaf photo or pick from gallery"),
          backgroundColor: AppColors.accentAmber,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
      _diagnosisResult = '';
    });

    try {
      final responseBody = await _diagnosisService.predictPlantDisease(
        _imageFile!,
        _selectedPlant,
      );

      final data = jsonDecode(responseBody) as Map<String, dynamic>;

      await _userRepo.savePredictionHistory('plant_diagnosis', {
        'crop': _selectedPlant,
        'result': data['result'],
        'confidence': data['confidence'],
      });

      if (mounted) {
        setState(() {
          _diagnosisResult = data['result'] ?? "Healthy Leaf";
          _confidence = ((data['confidence'] as num?) ?? 0.0).toDouble();
        });
        _animController.forward(from: 0.0);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceAll("Exception: ", "");
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          "Plant Doctor AI",
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                onPressed: () => Navigator.pop(context),
              )
            : null,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Scanner Viewfinder Card
            _buildScannerCard(),
            const SizedBox(height: 16),

            // Camera & Gallery Buttons
            _buildCaptureButtons(),
            const SizedBox(height: 20),

            // Plant Selector
            _buildPlantSelector(),
            const SizedBox(height: 20),

            // Diagnose Action Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _diagnosePlant,
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.psychology_rounded),
                label: Text(
                  _isLoading ? "Analyzing Leaf Pathology..." : "Run AI Diagnosis",
                  style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Diagnosis Result
            if (_diagnosisResult.isNotEmpty)
              FadeTransition(
                opacity: _fadeAnim,
                child: _buildResultCard(),
              ),

            if (_errorMessage.isNotEmpty) _buildErrorCard(),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildScannerCard() {
    return Container(
      height: 260,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _imageFile != null ? AppColors.accentGreen : AppColors.border,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: _imageFile != null
            ? Image.file(
                _imageFile!,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
              )
            : Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: Container(
                      color: AppColors.primaryContainer.withValues(alpha: 0.2),
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.camera_alt_outlined,
                          size: 42,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        "Scan Infected Leaf",
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Snap a photo in good lighting to detect diseases",
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildCaptureButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _pickImage(ImageSource.camera),
            icon: const Icon(Icons.camera_alt_rounded, size: 18),
            label: const Text("Camera"),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _pickImage(ImageSource.gallery),
            icon: const Icon(Icons.photo_library_rounded, size: 18),
            label: const Text("Gallery"),
          ),
        ),
      ],
    );
  }

  Widget _buildPlantSelector() {
    return AgriCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.eco_rounded, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                "Plant Species",
                style: GoogleFonts.outfit(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _plantOptions.map((plant) {
              final isSelected = _selectedPlant == plant;
              return ChoiceChip(
                label: Text(plant),
                selected: isSelected,
                selectedColor: AppColors.primary,
                backgroundColor: AppColors.surface,
                side: BorderSide(
                  color: isSelected ? AppColors.primary : AppColors.border,
                ),
                labelStyle: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? Colors.white : AppColors.textPrimary,
                ),
                onSelected: (selected) {
                  if (selected) setState(() => _selectedPlant = plant);
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard() {
    final bool isHealthy = _diagnosisResult.toLowerCase().contains("healthy");
    final Color badgeColor = isHealthy ? AppColors.accentGreen : AppColors.accentRed;

    return AgriCard(
      backgroundColor: isHealthy ? const Color(0xFFF0FDF4) : const Color(0xFFFEF2F2),
      border: Border.all(color: isHealthy ? const Color(0xFFBBF7D0) : const Color(0xFFFECACA)),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    isHealthy ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
                    color: badgeColor,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    "Pathology Result",
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: badgeColor,
                    ),
                  ),
                ],
              ),
              AgriStatusBadge(
                label: "${_confidence.toStringAsFixed(1)}% Match",
                color: badgeColor,
                isFilled: true,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            _diagnosisResult,
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (_confidence / 100).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: AppColors.border,
              valueColor: AlwaysStoppedAnimation(badgeColor),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            isHealthy
                ? "Your $_selectedPlant leaf shows no active signs of fungal or bacterial infection. Continue standard irrigation and pest inspection."
                : "Symptoms detected on $_selectedPlant. Isolate affected leaves to prevent spore transmission and consider targeted organic or chemical fungicide application.",
            style: GoogleFonts.inter(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 16),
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
              _errorMessage,
              style: GoogleFonts.inter(fontSize: 12, color: AppColors.accentRed),
            ),
          ),
        ],
      ),
    );
  }
}
