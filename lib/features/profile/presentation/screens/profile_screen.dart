// lib/features/profile/presentation/screens/profile_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import 'personal_info_screen.dart';
import 'security_screen.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../listings/presentation/providers/listings_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;

    return Scaffold(
      backgroundColor: AppColors.headerBg,
      body: Column(
        children: [
          if (user != null)
            _ProfileHeader(
              name: user.name,
              email: user.email,
              avatarUrl: user.photoUrl,
              rating: user.rating,
            ),
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.pageBg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                  child: Column(
                    children: [
                      if (user != null) _StatsCard(user: user),
                      const SizedBox(height: 20),
                      _MenuGroup(items: [
                        _MenuItem(
                          icon: Icons.person_outline, 
                          label: 'Kişisel Bilgiler',
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PersonalInfoScreen())),
                        ),
                        _MenuItem(
                          icon: Icons.shield_outlined, 
                          label: 'Güvenlik ve Şifre',
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SecurityScreen())),
                        ),
                      ]),
                      const SizedBox(height: 12),
                      _MenuGroup(items: const [
                        _MenuItem(icon: Icons.help_outline, label: 'Yardım Merkezi'),
                      ]),
                      const SizedBox(height: 20),
                      _LogoutButton(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Header ───────────────────────────────────────────────
class _ProfileHeader extends StatelessWidget {
  final String name;
  final String email;
  final String? avatarUrl;
  final double rating;

  const _ProfileHeader({
    required this.name,
    required this.email,
    this.avatarUrl,
    this.rating = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    final ratingText = rating > 0 ? rating.toStringAsFixed(1) : 'Yeni Üye';

    return Container(
      color: AppColors.headerBg,
      padding: const EdgeInsets.fromLTRB(20, 52, 20, 32),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Profil',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Icon(Icons.settings_outlined, color: Colors.white),
            ],
          ),
          const SizedBox(height: 20),
          // Avatar
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primary, width: 3),
            ),
            child: ClipOval(
              child: avatarUrl != null && avatarUrl!.isNotEmpty
                  ? Image.network(avatarUrl!, fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: Colors.grey[400],
                        child: const Icon(Icons.person, color: Colors.white, size: 40),
                      );
                    })
                  : Container(
                      color: Colors.grey[400],
                      child: const Icon(Icons.person, color: Colors.white, size: 40),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            name.isNotEmpty ? name : 'Kullanıcı',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              fontFamily: 'PlusJakartaSans',
            ),
          ),
          const SizedBox(height: 4),
          Text(
            email,
            style: const TextStyle(color: AppColors.textSecOnDark, fontSize: 14),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.star, color: AppColors.primary, size: 16),
              const SizedBox(width: 4),
              Text(
                ratingText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Stats Card ───────────────────────────────────────────
class _StatsCard extends ConsumerWidget {
  final UserEntity user;
  const _StatsCard({required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userListingsAsync = ref.watch(userListingsProvider(user.uid));

    final activeCount = userListingsAsync.maybeWhen(
      data: (listings) => listings.length.toString(),
      orElse: () => '-',
    );

    final salesCount = user.totalSales.toString();
    final ratingValue = user.rating > 0 ? user.rating.toStringAsFixed(1) : '-';

    return Transform.translate(
      offset: const Offset(0, -20),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            _StatItem(value: activeCount, label: 'Aktif İlan'),
            _Divider(),
            _StatItem(value: salesCount, label: 'Satış'),
            _Divider(),
            _StatItem(value: ratingValue, label: 'Puan'),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String value;
  final String label;
  const _StatItem({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              fontFamily: 'DMSans',
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 32, color: AppColors.border);
  }
}

// ─── Menu ─────────────────────────────────────────────────
class _MenuGroup extends StatelessWidget {
  final List<_MenuItem> items;
  const _MenuGroup({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: List.generate(items.length, (i) {
          final isLast = i == items.length - 1;
          return Column(
            children: [
              _MenuRow(item: items[i]),
              if (!isLast) const Divider(height: 1, color: AppColors.border, indent: 56),
            ],
          );
        }),
      ),
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const _MenuItem({required this.icon, required this.label, this.onTap});
}

class _MenuRow extends StatelessWidget {
  final _MenuItem item;
  const _MenuRow({required this.item});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: item.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(color: AppColors.primaryBg, shape: BoxShape.circle),
            child: Icon(item.icon, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              item.label,
              style: const TextStyle(
                color: Color(0xFF1A1A2E),
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textHint, size: 20),
        ],
        ),
      ),
    );
  }
}

// ─── Logout ───────────────────────────────────────────────
class _LogoutButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () async {
        await ref.read(authNotifierProvider.notifier).signOut();
      },
      child: const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'Çıkış Yap',
          style: TextStyle(
            color: Color(0xFFD94040),
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}