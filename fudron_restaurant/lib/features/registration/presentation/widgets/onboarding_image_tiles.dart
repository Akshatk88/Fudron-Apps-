import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:food_user_application/config/constants/app_constants.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/core/utils/responsive.dart';
import 'package:food_user_application/features/registration/domain/registration_form_data.dart';

Widget _preview(BuildContext context, OnboardingImage image, double height) {
  final file = image.file;
  if (file != null) {
    return kIsWeb
        ? Image.network(file.path, fit: BoxFit.cover)
        : Image.file(
            File(file.path),
            fit: BoxFit.cover,
            cacheHeight: (height * MediaQuery.devicePixelRatioOf(context))
                .round(),
          );
  }
  return CachedNetworkImage(
    imageUrl: AppConstants.resolveMediaUrl(image.url),
    fit: BoxFit.cover,
    errorWidget: (context, url, error) =>
        const Icon(Icons.broken_image_outlined),
  );
}

Widget _overlay(OnboardingImage image, VoidCallback onRemove) {
  return Stack(
    fit: StackFit.expand,
    children: [
      if (image.uploading)
        Container(
          color: Colors.black38,
          alignment: Alignment.center,
          child: const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: Colors.white,
            ),
          ),
        ),
      if (!image.uploading && image.error != null)
        Container(
          color: Colors.black45,
          alignment: Alignment.center,
          padding: const EdgeInsets.all(6),
          // Grid tiles are ~70dp on a 320dp phone: shrink rather than clip.
          child: const FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'Upload failed\nTap to retry',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      Positioned(
        top: 4,
        right: 4,
        child: GestureDetector(
          onTap: image.uploading ? null : onRemove,
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(
              color: Colors.black54,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.close, color: Colors.white, size: 14),
          ),
        ),
      ),
    ],
  );
}

/// Single image slot (profile / PAN / GST / FSSAI) with upload state.
class OnboardingImageTile extends StatelessWidget {
  const OnboardingImageTile({
    super.key,
    required this.label,
    required this.image,
    required this.onPick,
    required this.onRemove,
    this.required = false,
    this.height = 120,
    this.circular = false,
    this.hint = 'JPG, PNG, WebP',
  });

  final String label;
  final OnboardingImage? image;
  final VoidCallback onPick;
  final VoidCallback onRemove;
  final bool required;
  final double height;
  final bool circular;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final img = image;
    final radius = BorderRadius.circular(circular ? height : 14);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
            children: [
              TextSpan(text: label),
              if (required)
                const TextSpan(
                  text: ' *',
                  style: TextStyle(color: AppColors.error),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: img?.uploading == true ? null : onPick,
          child: Container(
            height: height,
            width: circular ? height : double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: radius,
              border: Border.all(color: Colors.black12),
            ),
            child: img == null
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.cloud_upload_outlined,
                        color: AppColors.primary,
                        size: 26,
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Tap to upload',
                        style: TextStyle(fontSize: 12, color: Colors.black45),
                      ),
                      Text(
                        hint,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.black38,
                        ),
                      ),
                    ],
                  )
                : ClipRRect(
                    borderRadius: radius,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _preview(context, img, height),
                        _overlay(img, onRemove),
                      ],
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

/// Menu photos grid — up to [maxCount] (web keeps 10).
class OnboardingImageGrid extends StatelessWidget {
  const OnboardingImageGrid({
    super.key,
    required this.images,
    required this.onAdd,
    required this.onRemove,
    required this.onRetry,
    this.maxCount = 10,
  });

  final List<OnboardingImage> images;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;
  final ValueChanged<int> onRetry;
  final int maxCount;

  @override
  Widget build(BuildContext context) {
    // 3 columns on phones, more on tablets so tiles don't get huge.
    return LayoutBuilder(
      builder: (context, constraints) => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: images.length < maxCount ? images.length + 1 : images.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: adaptiveColumnCount(
            constraints.maxWidth,
            minTileWidth: 110,
            min: 3,
            max: 6,
          ),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemBuilder: (context, index) {
          if (index == images.length) {
            return GestureDetector(
              onTap: onAdd,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.black12),
                ),
                child: Icon(
                  Icons.add_photo_alternate_outlined,
                  color: AppColors.primary,
                ),
              ),
            );
          }
          final img = images[index];
          return GestureDetector(
            onTap: img.error != null && !img.uploading
                ? () => onRetry(index)
                : null,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _preview(context, img, 110),
                  _overlay(img, () => onRemove(index)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
