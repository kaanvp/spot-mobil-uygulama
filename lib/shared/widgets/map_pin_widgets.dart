// lib/shared/widgets/map_pin_widgets.dart

import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

// --- Tekil İlan Pini ---
class SingleListingPin extends StatelessWidget {
  final String imageUrl;
  final double size;

  const SingleListingPin({super.key, required this.imageUrl, this.size = 40.0});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.primary, width: 2),
        color: Colors.white,
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2))],
      ),
      child: ClipOval(
        child: imageUrl.isNotEmpty
            ? Image.network(imageUrl, fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) => const Icon(Icons.inventory_2, color: Colors.grey, size: 20))
            : const Icon(Icons.inventory_2, color: Colors.grey, size: 20),
      ),
    );
  }
}

// --- Bundle (Paket) Pini ---
class BundlePin extends StatelessWidget {
  final String imageUrl;
  final int itemCount;
  final double size;

  const BundlePin({super.key, required this.imageUrl, required this.itemCount, this.size = 50.0});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size + 10,
      height: size + 10,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Hexagon shape with border
          CustomPaint(
            size: Size(size, size),
            painter: _HexagonBorderPainter(color: AppColors.warning, width: 2.5),
            child: ClipPath(
              clipper: _HexagonClipper(),
              child: SizedBox(
                width: size,
                height: size,
                child: imageUrl.isNotEmpty
                    ? Image.network(imageUrl, fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) => Container(color: Colors.grey[200], child: const Icon(Icons.inventory_2, color: Colors.grey, size: 24)))
                    : Container(color: Colors.grey[200], child: const Icon(Icons.inventory_2, color: Colors.grey, size: 24)),
              ),
            ),
          ),
          // Badge
          Positioned(
            top: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(color: AppColors.error, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 2, offset: Offset(0, 1))]),
              child: Text('$itemCount', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

class _HexagonClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    final width = size.width;
    final height = size.height;
    path.moveTo(width * 0.5, 0);
    path.lineTo(width, height * 0.25);
    path.lineTo(width, height * 0.75);
    path.lineTo(width * 0.5, height);
    path.lineTo(0, height * 0.75);
    path.lineTo(0, height * 0.25);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _HexagonBorderPainter extends CustomPainter {
  final Color color;
  final double width;

  _HexagonBorderPainter({required this.color, required this.width});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;

    final path = Path();
    final w = size.width;
    final h = size.height;
    path.moveTo(w * 0.5, 0);
    path.lineTo(w, h * 0.25);
    path.lineTo(w, h * 0.75);
    path.lineTo(w * 0.5, h);
    path.lineTo(0, h * 0.75);
    path.lineTo(0, h * 0.25);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// --- Eşya İstiyorum (Request) Pini ---
class ItemRequestPin extends StatelessWidget {
  final String category;
  final double size;

  const ItemRequestPin({super.key, required this.category, this.size = 40.0});

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Mobilya': return Icons.chair;
      case 'Elektronik': return Icons.devices;
      case 'Beyaz Eşya': return Icons.kitchen;
      case 'Mutfak': return Icons.restaurant;
      case 'Tekstil': return Icons.checkroom;
      default: return Icons.category;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DashedCirclePainter(color: const Color(0xFF4A90D9), strokeWidth: 2, dashWidth: 4, dashSpace: 3),
        child: Container(
          decoration: BoxDecoration(color: const Color(0xFF4A90D9).withValues(alpha: 0.1), shape: BoxShape.circle),
          child: Center(
            child: Icon(_getCategoryIcon(category), color: const Color(0xFF4A90D9), size: size * 0.5),
          ),
        ),
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double dashWidth;
  final double dashSpace;

  _DashedCirclePainter({required this.color, required this.strokeWidth, required this.dashWidth, required this.dashSpace});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final double radius = size.width / 2;
    final double circumference = 2 * 3.141592653589793238 * radius;
    final int dashCount = (circumference / (dashWidth + dashSpace)).floor();

    for (int i = 0; i < dashCount; i++) {
      final double startAngle = (i * (dashWidth + dashSpace)) / radius;
      final double sweepAngle = dashWidth / radius;
      canvas.drawArc(
        Rect.fromCircle(center: Offset(radius, radius), radius: radius),
        startAngle,
        sweepAngle,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
