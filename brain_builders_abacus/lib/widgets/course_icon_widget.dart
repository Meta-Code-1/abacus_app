import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import '../models/course.dart';

class CourseIconWidget extends StatelessWidget {
  final CourseModel course;
  final String fallbackAsset;
  final double size;
  final BoxFit fit;

  const CourseIconWidget({
    super.key,
    required this.course,
    required this.fallbackAsset,
    this.size = 90,
    this.fit = BoxFit.contain,
  });

  @override
  Widget build(BuildContext context) {
    // 1. Check if course has base64 icon_data stored in database
    if (course.iconData != null && course.iconData!.trim().isNotEmpty) {
      try {
        final raw = course.iconData!.trim();
        final cleanBase64 = raw.contains(',') ? raw.split(',').last : raw;
        final bytes = base64Decode(cleanBase64.trim());
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(
            bytes,
            height: size,
            width: size,
            fit: fit,
            errorBuilder: (context, error, stackTrace) => _buildAssetFallback(),
          ),
        );
      } catch (_) {
        // Fallthrough if base64 decode fails
      }
    }

    // 2. Check if course has icon_url stored in database
    if (course.iconUrl != null && course.iconUrl!.trim().isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          course.iconUrl!.trim(),
          height: size,
          width: size,
          fit: fit,
          errorBuilder: (context, error, stackTrace) => _buildAssetFallback(),
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return SizedBox(
              height: size,
              width: size,
              child: const Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            );
          },
        ),
      );
    }

    // 3. Asset Fallback
    return _buildAssetFallback();
  }

  Widget _buildAssetFallback() {
    String asset = fallbackAsset;
    final nameLower = course.name.toLowerCase();
    final iconLower = course.iconName.toLowerCase();
    if (nameLower.contains('chess') || iconLower.contains('chess')) {
      asset = 'assets/images/30.png';
    }

    return Image.asset(
      asset,
      height: size,
      width: size,
      cacheHeight: 250,
      fit: fit,
      errorBuilder: (context, error, stackTrace) => Icon(
        Icons.school_outlined,
        size: size * 0.6,
        color: Colors.grey.shade600,
      ),
    );
  }
}
