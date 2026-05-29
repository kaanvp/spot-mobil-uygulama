// lib/core/router/app_router.dart

import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/listings/presentation/screens/listings_screen.dart';
import '../../features/listing_detail/presentation/screens/listing_detail_screen.dart';
import '../../features/messages/presentation/screens/messages_screen.dart';
import '../../features/messages/presentation/screens/chat_detail_screen.dart';
import '../../features/create_listing/presentation/screens/create_listing_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/favorites/presentation/screens/favorites_screen.dart';
import '../../features/bundles/presentation/screens/create_bundle_screen.dart';
import '../../features/bundles/presentation/screens/bundle_detail_screen.dart';
import '../../features/item_requests/presentation/screens/create_item_request_screen.dart';
import '../../features/item_requests/presentation/screens/item_request_detail_screen.dart';
import '../shell/main_shell.dart';

// ── Route sabitleri ───────────────────────────────────────
abstract class AppRoutes {
  static const home          = '/';
  static const login         = '/login';
  static const listings      = '/listings';
  static const listingDetail = '/listings/:id';
  static const createListing = '/create';
  static const messages      = '/messages';
  static const favorites     = '/favorites';
  static const chatDetail     = '/chat/:roomId';
  static const profile       = '/profile';
  static const createBundle       = '/create-bundle';
  static const bundleDetail       = '/bundles/:id';
  static const createItemRequest  = '/create-request';
  static const itemRequestDetail  = '/requests/:id';
}

// ── Firebase Auth dinleyici (GoRouter refreshListenable için) ───
class _FirebaseAuthNotifier extends ChangeNotifier {
  late final StreamSubscription<User?> _sub;

  _FirebaseAuthNotifier() {
    _sub = FirebaseAuth.instance.authStateChanges().listen((_) {
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

// ── GoRouter provider ─────────────────────────────────────
final appRouterProvider = Provider<GoRouter>((ref) {
  final authNotifier = _FirebaseAuthNotifier();
  ref.onDispose(() => authNotifier.dispose());

  final router = GoRouter(
    initialLocation: AppRoutes.home,
    debugLogDiagnostics: true,
    refreshListenable: authNotifier,
    redirect: (context, state) {
      // Firebase Auth'u senkron okuyoruz — her zaman güncel, cache yok.
      final isLoggedIn = FirebaseAuth.instance.currentUser != null;
      final isLoginRoute = state.matchedLocation == AppRoutes.login;

      if (!isLoggedIn && !isLoginRoute) return AppRoutes.login;
      if (isLoggedIn && isLoginRoute) return AppRoutes.home;
      return null;
    },
    routes: [
      // ── Login (shell dışı) ────────────────────────────
      GoRoute(
        path: AppRoutes.login,
        pageBuilder: (context, state) => _fadePage(state, const LoginScreen()),
      ),

      // ── Shell (Bottom Nav) ────────────────────────────
      ShellRoute(
        builder: (context, state, child) => MainShell(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.home,
            pageBuilder: (context, state) =>
                _fadePage(state, const HomeScreen()),
          ),
          GoRoute(
            path: AppRoutes.listings,
            pageBuilder: (context, state) =>
                _fadePage(state, const ListingsScreen()),
          ),
          GoRoute(
            path: AppRoutes.messages,
            pageBuilder: (context, state) =>
                _fadePage(state, const MessagesScreen()),
          ),
          GoRoute(
            path: AppRoutes.favorites,
            pageBuilder: (context, state) =>
                _fadePage(state, const FavoritesScreen()),
          ),
          GoRoute(
            path: AppRoutes.profile,
            pageBuilder: (context, state) =>
                _fadePage(state, const ProfileScreen()),
          ),
        ],
      ),

      // ── Shell dışı (full-screen) ──────────────────────
      GoRoute(
        path: AppRoutes.chatDetail,
        pageBuilder: (context, state) {
          final roomId = state.pathParameters['roomId'] ?? '';
          return _slidePage(state, ChatDetailScreen(roomId: roomId));
        },
      ),
      GoRoute(
        path: AppRoutes.listingDetail,
        pageBuilder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return _slidePage(state, ListingDetailScreen(listingId: id));
        },
      ),
      GoRoute(
        path: AppRoutes.createListing,
        pageBuilder: (context, state) =>
            _slidePage(state, const CreateListingScreen()),
      ),
      GoRoute(
        path: AppRoutes.createBundle,
        pageBuilder: (context, state) =>
            _slidePage(state, const CreateBundleScreen()),
      ),
      GoRoute(
        path: AppRoutes.bundleDetail,
        pageBuilder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return _slidePage(state, BundleDetailScreen(bundleId: id));
        },
      ),
      GoRoute(
        path: AppRoutes.createItemRequest,
        pageBuilder: (context, state) =>
            _slidePage(state, const CreateItemRequestScreen()),
      ),
      GoRoute(
        path: AppRoutes.itemRequestDetail,
        pageBuilder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return _slidePage(state, ItemRequestDetailScreen(requestId: id));
        },
      ),
    ],
  );

  return router;
});

// ── Eski (provider'sız) appRouter — geçiş uyumluluğu için ──
// main.dart henüz provider tabanlı routerProvider'a geçilmemişse
// bu global değişkeni kullanabilirsin; sonraki adımda kaldırılacak.
final appRouter = GoRouter(
  initialLocation: AppRoutes.home,
  debugLogDiagnostics: true,
  routes: [
    GoRoute(
      path: AppRoutes.login,
      pageBuilder: (context, state) => _fadePage(state, const LoginScreen()),
    ),
    ShellRoute(
      builder: (context, state, child) => MainShell(child: child),
      routes: [
        GoRoute(
          path: AppRoutes.home,
          pageBuilder: (context, state) =>
              _fadePage(state, const HomeScreen()),
        ),
        GoRoute(
          path: AppRoutes.listings,
          pageBuilder: (context, state) =>
              _fadePage(state, const ListingsScreen()),
        ),
        GoRoute(
          path: AppRoutes.messages,
          pageBuilder: (context, state) =>
              _fadePage(state, const MessagesScreen()),
        ),
        GoRoute(
          path: AppRoutes.favorites,
          pageBuilder: (context, state) =>
              _fadePage(state, const FavoritesScreen()),
        ),
        GoRoute(
          path: AppRoutes.profile,
          pageBuilder: (context, state) =>
              _fadePage(state, const ProfileScreen()),
        ),
      ],
    ),
    GoRoute(
      path: AppRoutes.listingDetail,
      pageBuilder: (context, state) {
        final id = state.pathParameters['id'] ?? '';
        return _slidePage(state, ListingDetailScreen(listingId: id));
      },
    ),
    GoRoute(
      path: AppRoutes.createListing,
      pageBuilder: (context, state) =>
          _slidePage(state, const CreateListingScreen()),
    ),
    GoRoute(
      path: AppRoutes.createBundle,
      pageBuilder: (context, state) =>
          _slidePage(state, const CreateBundleScreen()),
    ),
    GoRoute(
      path: AppRoutes.bundleDetail,
      pageBuilder: (context, state) {
        final id = state.pathParameters['id'] ?? '';
        return _slidePage(state, BundleDetailScreen(bundleId: id));
      },
    ),
    GoRoute(
      path: AppRoutes.createItemRequest,
      pageBuilder: (context, state) =>
          _slidePage(state, const CreateItemRequestScreen()),
    ),
    GoRoute(
      path: AppRoutes.itemRequestDetail,
      pageBuilder: (context, state) {
        final id = state.pathParameters['id'] ?? '';
        return _slidePage(state, ItemRequestDetailScreen(requestId: id));
      },
    ),
  ],
);

// ── Geçiş animasyonları ───────────────────────────────────
CustomTransitionPage<void> _fadePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 200),
    transitionsBuilder: (context, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}

CustomTransitionPage<void> _slidePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 300),
    transitionsBuilder: (context, animation, _, child) {
      final tween = Tween(
        begin: const Offset(0, 1),
        end: Offset.zero,
      ).chain(CurveTween(curve: Curves.easeOutCubic));
      return SlideTransition(position: animation.drive(tween), child: child);
    },
  );
}