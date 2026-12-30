import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/application/auth_controller.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/catalog/presentation/catalog_screen.dart';
import '../features/catalog/presentation/product_detail_screen.dart';
import '../features/commerce/presentation/account_screen.dart';
import '../features/commerce/presentation/cart_screen.dart';
import '../features/commerce/presentation/checkout_screen.dart';
import '../features/commerce/presentation/measurements_screen.dart';
import '../features/commerce/presentation/orders_screen.dart';
import '../features/commerce/presentation/tailoring_screen.dart';
import '../features/commerce/presentation/wishlist_screen.dart';
import '../features/home/presentation/home_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    redirect: (_, state) {
      final path = state.uri.path;
      if (path == '/' ||
          path == '/login' ||
          path == '/shop' ||
          path.startsWith('/shop/')) {
        return null;
      }
      final auth = ref.read(authControllerProvider);
      if (auth.value == null) return '/login';
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/shop', builder: (_, _) => const CatalogScreen()),
      GoRoute(
        path: '/shop/:slug',
        builder: (_, state) =>
            ProductDetailScreen(slug: state.pathParameters['slug']!),
      ),
      GoRoute(path: '/cart', builder: (_, _) => const CartScreen()),
      GoRoute(path: '/account', builder: (_, _) => const AccountScreen()),
      GoRoute(
        path: '/measurements',
        builder: (_, _) => const MeasurementsScreen(),
      ),
      GoRoute(path: '/wishlist', builder: (_, _) => const WishlistScreen()),
      GoRoute(path: '/checkout', builder: (_, _) => const CheckoutScreen()),
      GoRoute(path: '/orders', builder: (_, _) => const OrdersScreen()),
      GoRoute(
        path: '/orders/:uuid',
        builder: (_, state) =>
            OrderDetailScreen(uuid: state.pathParameters['uuid']!),
      ),
      GoRoute(path: '/tailoring', builder: (_, _) => const TailoringScreen()),
      GoRoute(
        path: '/tailoring/new',
        builder: (_, _) => const TailoringCreateScreen(),
      ),
      GoRoute(
        path: '/tailoring/:uuid',
        builder: (_, state) =>
            TailoringDetailScreen(uuid: state.pathParameters['uuid']!),
      ),
    ],
  );
  ref.listen(authControllerProvider, (_, _) => router.refresh());
  ref.onDispose(router.dispose);
  return router;
});
