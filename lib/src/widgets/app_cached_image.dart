import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:climapp_cc20262/src/services/image_cache_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Widget reutilizável para imagens PNG/JPEG em rede com cache offline e fallback
class AppCachedImage extends StatelessWidget {
  const AppCachedImage({
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.fallbackIcon = Icons.cloud_queue_rounded,
    super.key,
  });

  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return Icon(fallbackIcon, size: width ?? 32, color: Colors.white70);
    }

    return CachedNetworkImage(
      imageUrl: imageUrl,
      width: width,
      height: height,
      fit: fit,
      cacheManager: AppCacheManager.instance,
      placeholder: (context, url) => SizedBox(
        width: width,
        height: height,
        child: const Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white70),
          ),
        ),
      ),
      errorWidget: (context, url, error) => Icon(
        fallbackIcon,
        size: width ?? 32,
        color: Colors.white70,
      ),
    );
  }
}

/// Widget para exibição de SVGs em rede com suporte a cache offline via CacheManager
class AppCachedSvgImage extends StatelessWidget {
  const AppCachedSvgImage({
    required this.imageUrl,
    this.width,
    this.height,
    this.fallbackIcon = Icons.wb_sunny_rounded,
    super.key,
  });

  final String imageUrl;
  final double? width;
  final double? height;
  final IconData fallbackIcon;

  Future<File?> _fetchCachedSvg(String url) async {
    try {
      return await AppCacheManager.instance.getSingleFile(url);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return Icon(fallbackIcon, size: width ?? 40, color: Colors.white70);
    }

    return FutureBuilder<File?>(
      future: _fetchCachedSvg(imageUrl),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            snapshot.hasData &&
            snapshot.data != null &&
            snapshot.data!.existsSync()) {
          return SvgPicture.file(
            snapshot.data!,
            width: width,
            height: height,
          );
        }

        // Tentar renderização direta via SvgPicture.network como fallback gracioso
        return SvgPicture.network(
          imageUrl,
          width: width,
          height: height,
          placeholderBuilder: (context) => SizedBox(
            width: width,
            height: height,
            child: const Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white54),
              ),
            ),
          ),
        );
      },
    );
  }
}
