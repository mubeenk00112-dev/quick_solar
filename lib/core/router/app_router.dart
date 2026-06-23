import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/pages/splash_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/calculator/presentation/pages/calculator_page.dart';
import '../../features/marketplace/presentation/pages/marketplace_page.dart';
import '../../features/marketplace/presentation/pages/product_detail_page.dart';
import '../../features/marketplace/presentation/pages/product_compare_page.dart';
import '../../features/marketplace/presentation/pages/add_edit_product_page.dart';
import '../../features/quotation/presentation/pages/quotations_page.dart';
import '../../features/quotation/presentation/pages/create_quotation_page.dart';
import '../../features/quotation/presentation/pages/quotation_detail_page.dart';
import '../../features/quotation/presentation/pages/submit_quotation_page.dart';
import '../../features/requests/presentation/pages/requests_page.dart';
import '../../features/requests/presentation/pages/provider_jobs_page.dart';
import '../../features/requests/presentation/pages/request_detail_page.dart';
import '../../features/requests/presentation/pages/vendor_dashboard_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/profile/presentation/pages/edit_profile_page.dart';
import '../../features/service_provider/presentation/pages/service_provider_dashboard_page.dart';
import '../../features/service_provider/presentation/pages/providers_list_page.dart';
import '../../features/service_provider/presentation/pages/service_provider_detail_page.dart';
import '../../features/auth/domain/entities/user_entity.dart';
import '../widgets/main_scaffold.dart';

// Ye class app ke auth state ko monitor karti hai (ke user login hai ya logout)
// Taake jab state change ho tou app ki routing automatically refresh ho jaye
class RouterNotifier extends ChangeNotifier {
  final Ref _ref;
  RouterNotifier(this._ref) {
    _ref.listen(authStateProvider, (_, __) => notifyListeners());
  }
}

// Ye hamara main App Router hai jo GoRouter use karta hai
final appRouterProvider = Provider<GoRouter>((ref) {
  // da warla path warkai driver dai laka
  final notifier = RouterNotifier(
    ref,
  ); // dalta ki check kege laka da Id card pa shan che police e darla chec kaii

  return GoRouter(
    initialLocation:
        '/splash', // App start hote hi pehle Splash screen open hogi
    refreshListenable:
        notifier, // Agar auth state change ho tou router update ho
    // Redirect logic: Ye faisla karta hai ke user ko kis page pe bhejna hai
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);
      final isLoggedIn =
          authState.valueOrNull !=
          null; // Check karta hai ke user logged in hai ya nahi
      final isSplash = state.matchedLocation == '/splash';
      final isAuth = state.matchedLocation.startsWith('/auth');

      if (isSplash) return null; // Agar splash pe hai tou wahin rehne do

      // Agar backend se abhi check ho raha hai ke user logged in hai ya nahi (loading)
      if (authState.isLoading) return null;

      // Agar user logged in nahi hai aur auth pages (login/register) pe bhi nahi hai, tou login pe bhej do
      if (!isLoggedIn && !isAuth) return '/auth/login';

      // Agar user logged in hai aur login/register page kholne ki koshish kare tou...
      if (isLoggedIn && isAuth) {
        final role =
            authState
                .valueOrNull
                ?.role; // User ka role (Client, Vendor, ServiceProvider)

        // Mukhtalif routes (pages) ke liye checks
        final isVendorRoute =
            state.matchedLocation.startsWith('/vendor-dashboard') ||
            state.matchedLocation.startsWith('/quotations') ||
            state.matchedLocation.startsWith('/requests');
        final isProviderRoute =
            state.matchedLocation.startsWith('/provider-jobs') ||
            state.matchedLocation.startsWith('/provider-dashboard') ||
            state.matchedLocation.startsWith('/providers');
        final isMarketplace = state.matchedLocation.startsWith('/marketplace');
        final isProfile = state.matchedLocation.startsWith('/profile');

        // Agar user Vendor hai aur wo ghalti se kisi aur role ke page pe ja raha hai, tou usay wapas apne dashboard pe bhej do
        if (role == UserRole.vendor &&
            !isVendorRoute &&
            !isMarketplace &&
            !isProfile) {
          return '/vendor-dashboard';
        }
        // Agar user Service Provider hai tou usko uske jobs page pe rakho
        if (role == UserRole.serviceProvider &&
            !isProviderRoute &&
            !isProfile) {
          return '/provider-jobs';
        }

        // Agar Client hai tou usay Home (Calculator) page pe bhej do
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (context, state) => const SplashPage()),
      GoRoute(
        path: '/auth/login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/auth/register',
        builder: (context, state) => const RegisterPage(),
      ),
      // ShellRoute ka matlab hai ke in sab pages ke ird-gird ek common UI hogi (jaise Bottom Navigation Bar wala MainScaffold)
      ShellRoute(
        builder: (context, state, child) => MainScaffold(child: child),
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => const CalculatorPage(),
          ),
          GoRoute(
            path: '/calculator',
            builder: (context, state) => const CalculatorPage(),
          ),
          // ── Vendor Dashboard ─────────────────────────────────────────
          GoRoute(
            path: '/vendor-dashboard',
            builder: (context, state) => const VendorDashboardPage(),
          ),
          // ── Marketplace ───────────────────────────────────────────────
          GoRoute(
            path: '/marketplace',
            builder: (context, state) => const MarketplacePage(),
            routes: [
              GoRoute(
                path: 'product/:id',
                builder:
                    (context, state) => ProductDetailPage(
                      productId: state.pathParameters['id']!,
                    ),
              ),
              GoRoute(
                path: 'compare',
                builder: (context, state) => const ProductComparePage(),
              ),
              GoRoute(
                path: 'add',
                builder: (context, state) => const AddEditProductPage(),
              ),
              GoRoute(
                path: 'edit/:id',
                builder:
                    (context, state) => AddEditProductPage(
                      productId: state.pathParameters['id'],
                    ),
              ),
            ],
          ),
          // ── Quotations ────────────────────────────────────────────────
          GoRoute(
            path: '/quotations',
            builder: (context, state) => const QuotationsPage(),
            routes: [
              GoRoute(
                path: 'create',
                builder: (context, state) => const CreateQuotationPage(),
              ),
              GoRoute(
                path: ':id',
                builder:
                    (context, state) => QuotationDetailPage(
                      quotationId: state.pathParameters['id']!,
                    ),
              ),
            ],
          ),
          // ── Requests ──────────────────────────────────────────────────
          GoRoute(
            path: '/requests',
            builder: (context, state) => const RequestsPage(),
            routes: [
              GoRoute(
                path: ':id',
                builder:
                    (context, state) => RequestDetailPage(
                      requestId: state.pathParameters['id']!,
                    ),
                routes: [
                  // Vendor submits a quotation for this specific request
                  GoRoute(
                    path: 'quote',
                    builder:
                        (context, state) => SubmitQuotationPage(
                          requestId: state.pathParameters['id']!,
                        ),
                  ),
                ],
              ),
            ],
          ),
          // ── Service Providers ─────────────────────────────────────────
          GoRoute(
            path: '/provider-jobs',
            builder: (context, state) => const ProviderJobsPage(),
          ),
          GoRoute(
            path: '/provider-dashboard',
            builder: (context, state) => const ServiceProviderDashboardPage(),
          ),
          GoRoute(
            path: '/providers',
            builder: (context, state) => const ProvidersListPage(),
            routes: [
              GoRoute(
                path: ':id',
                builder:
                    (context, state) => ServiceProviderDetailPage(
                      providerId: state.pathParameters['id']!,
                    ),
              ),
            ],
          ),
          // ── Profile ───────────────────────────────────────────────────
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfilePage(),
            routes: [
              GoRoute(
                path: 'edit',
                builder: (context, state) => const EditProfilePage(),
              ),
            ],
          ),
        ],
      ),
    ],

    // Agar koi ghalat URL daal de ya page na milay tou ye error screen chalay gi
    errorBuilder:
        (context, state) => Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                Text('Page not found: ${state.error}'),
                TextButton(
                  onPressed: () => context.go('/home'),
                  child: const Text('Go Home'),
                ),
              ],
            ),
          ),
        ),
  );
});
