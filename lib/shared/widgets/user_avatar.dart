// lib/shared/widgets/user_avatar.dart

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/theme/app_colors.dart';

class UserAvatar extends StatelessWidget {
  final String? photoUrl;
  final double radius;
  final IconData placeholderIcon;
  final Color? backgroundColor;

  const UserAvatar({
    super.key,
    this.photoUrl,
    this.radius = 20,
    this.placeholderIcon = Icons.person,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final size = radius * 2;
    
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: backgroundColor ?? AppColors.primaryBg,
      ),
      child: ClipOval(
        child: (photoUrl != null && photoUrl!.isNotEmpty)
            ? CachedNetworkImage(
                imageUrl: photoUrl!,
                fit: BoxFit.cover,
                width: size,
                height: size,
                placeholder: (context, url) => Shimmer.fromColors(
                  baseColor: Colors.grey[300]!,
                  highlightColor: Colors.grey[100]!,
                  child: Container(
                    width: size,
                    height: size,
                    color: Colors.white,
                  ),
                ),
                errorWidget: (context, url, error) => Icon(
                  placeholderIcon,
                  color: AppColors.primary,
                  size: radius,
                ),
              )
            : Icon(
                placeholderIcon,
                color: AppColors.primary,
                size: radius,
              ),
      ),
    );
  }
}
