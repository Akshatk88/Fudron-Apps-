import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Opens [url] full screen, pinch-to-zoom, on a dark backdrop.
Future<void> showNetworkImageViewer(
  BuildContext context,
  String url, {
  String title = '',
}) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.92),
    useRootNavigator: true,
    builder: (dialogContext) => Dialog.fullscreen(
      backgroundColor: Colors.transparent,
      child: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 5,
                child: Center(
                  child: CachedNetworkImage(
                    imageUrl: url,
                    fit: BoxFit.contain,
                    placeholder: (_, _) =>
                        const CircularProgressIndicator(color: Colors.white),
                    errorWidget: (_, _, _) => const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.broken_image_outlined,
                          color: Colors.white70,
                          size: 48,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Could not load the image',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 4,
              left: 4,
              right: 4,
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.of(dialogContext).pop(),
                  ),
                  if (title.isNotEmpty)
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A small rounded thumbnail of [url] that opens [showNetworkImageViewer].
class NetworkImageThumbnail extends StatelessWidget {
  const NetworkImageThumbnail({
    super.key,
    required this.url,
    this.size = 44,
    this.viewerTitle = '',
  });

  final String url;
  final double size;
  final String viewerTitle;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => showNetworkImageViewer(context, url, title: viewerTitle),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: CachedNetworkImage(
          imageUrl: url,
          width: size,
          height: size,
          fit: BoxFit.cover,
          placeholder: (_, _) => Container(
            width: size,
            height: size,
            color: Colors.grey.withValues(alpha: 0.15),
          ),
          errorWidget: (_, _, _) => Container(
            width: size,
            height: size,
            color: Colors.grey.withValues(alpha: 0.15),
            child: const Icon(
              Icons.broken_image_outlined,
              size: 18,
              color: Colors.grey,
            ),
          ),
        ),
      ),
    );
  }
}
