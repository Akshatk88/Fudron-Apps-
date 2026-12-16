import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:food_user_application/config/constants/app_constants.dart';

/// Square dish / add-on photo with a fallback icon.
class MenuThumbnail extends StatelessWidget {
  const MenuThumbnail({super.key, required this.image, this.size = 64});

  final String image;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = AppConstants.resolveMediaUrl(image);
    final fallback = Container(
      width: size,
      height: size,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Icon(Icons.fastfood, color: Colors.grey),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: url.isEmpty
          ? fallback
          : CachedNetworkImage(
              imageUrl: url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              memCacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
                  .round(),
              placeholder: (_, _) => fallback,
              errorWidget: (_, _, _) => fallback,
            ),
    );
  }
}
