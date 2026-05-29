// lib/core/shell/main_shell.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../shared/widgets/app_bottom_nav.dart';
import '../router/app_router.dart';

class MainShell extends ConsumerWidget {
  final Widget child;
  const MainShell({super.key, required this.child});

  int _currentIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    if (location.startsWith(AppRoutes.listings))  return 1;
    if (location.startsWith(AppRoutes.messages))  return 3;
    if (location.startsWith(AppRoutes.profile))   return 4;
    if (location.startsWith(AppRoutes.favorites)) return -1;
    return 0; // home
  }

  void _onNavTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go(AppRoutes.home);
        break;
      case 1:
        context.go(AppRoutes.listings);
        break;
      case 2:
        // FAB — Seçenekli menü aç
        showModalBottomSheet(
          context: context,
          backgroundColor: Colors.transparent,
          builder: (context) => Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Ne yapmak istersiniz?',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6C63FF).withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.add_box, color: Color(0xFF6C63FF)),
                  ),
                  title: const Text('Tekil İlan Ver', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('Tek bir eşyayı satışa çıkarın', style: TextStyle(fontSize: 12)),
                  onTap: () {
                    Navigator.pop(context);
                    context.push(AppRoutes.createListing);
                  },
                ),
                const Divider(),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8A030).withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.inventory_2, color: Color(0xFFE8A030)),
                  ),
                  title: const Text('Taşınma Paketi Oluştur', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('Birden fazla eşyayı tek pakette satın', style: TextStyle(fontSize: 12)),
                  onTap: () {
                    Navigator.pop(context);
                    context.push(AppRoutes.createBundle);
                  },
                ),
                const Divider(),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4A90D9).withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.search, color: Color(0xFF4A90D9)),
                  ),
                  title: const Text('Eşya İstiyorum Talebi', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('Aradığınız eşyayı yakındaki satıcılara duyurun', style: TextStyle(fontSize: 12)),
                  onTap: () {
                    Navigator.pop(context);
                    context.push(AppRoutes.createItemRequest);
                  },
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
        break;
      case 3:
        context.go(AppRoutes.messages);
        break;
      case 4:
        context.go(AppRoutes.profile);
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: child,
      bottomNavigationBar: AppBottomNav(
        currentIndex: _currentIndex(context),
        onTap: (i) => _onNavTap(context, i),
      ),
    );
  }
}