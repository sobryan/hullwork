import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'services/api_service.dart';
import 'providers/auth_provider.dart';
import 'pages/login_page.dart';
import 'pages/dashboard_page.dart';
import 'pages/customers_page.dart';
import 'pages/work_orders_page.dart';
import 'pages/work_order_detail_page.dart';
import 'pages/bay_board_page.dart';
import 'pages/parts_page.dart';
import 'pages/schedule_page.dart';
import 'theme.dart';

void main() {
  runApp(const HullWorkApp());
}

class HullWorkApp extends StatelessWidget {
  const HullWorkApp({super.key});

  @override
  Widget build(BuildContext context) {
    final apiService = ApiService();
    return MultiProvider(
      providers: [
        Provider<ApiService>.value(value: apiService),
        ChangeNotifierProvider(create: (_) => AuthProvider(apiService)),
      ],
      child: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          final router = GoRouter(
            initialLocation: auth.isAuthenticated ? '/dashboard' : '/login',
            redirect: (context, state) {
              if (auth.loading) return null;
              final loggedIn = auth.isAuthenticated;
              final loggingIn = state.matchedLocation == '/login';
              if (!loggedIn && !loggingIn) return '/login';
              if (loggedIn && loggingIn) return '/dashboard';
              return null;
            },
            routes: [
              GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
              ShellRoute(
                builder: (context, state, child) => AppShell(child: child),
                routes: [
                  GoRoute(path: '/dashboard', builder: (_, __) => const DashboardPage()),
                  GoRoute(path: '/work-orders', builder: (_, __) => const WorkOrdersPage()),
                  GoRoute(path: '/work-orders/:id', builder: (_, state) =>
                      WorkOrderDetailPage(id: state.pathParameters['id']!)),
                  GoRoute(path: '/customers', builder: (_, __) => const CustomersPage()),
                  GoRoute(path: '/bay-board', builder: (_, __) => const BayBoardPage()),
                  GoRoute(path: '/parts', builder: (_, __) => const PartsPage()),
                  GoRoute(path: '/schedule', builder: (_, __) => const SchedulePage()),
                ],
              ),
            ],
          );

          return MaterialApp.router(
            title: 'HullWork',
            theme: appTheme,
            routerConfig: router,
            debugShowCheckedModeBanner: false,
          );
        },
      ),
    );
  }
}

class _NavItem {
  final String path;
  final String label;
  final IconData icon;
  const _NavItem(this.path, this.label, this.icon);
}

const _navItems = [
  _NavItem('/dashboard', 'Dashboard', Icons.dashboard),
  _NavItem('/work-orders', 'Work Orders', Icons.build),
  _NavItem('/customers', 'Customers', Icons.people),
  _NavItem('/bay-board', 'Bay Board', Icons.grid_view),
  _NavItem('/parts', 'Parts', Icons.inventory_2),
  _NavItem('/schedule', 'Schedule', Icons.calendar_today),
];

class AppShell extends StatelessWidget {
  final Widget child;
  const AppShell({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final auth = context.watch<AuthProvider>();
    final isWide = MediaQuery.of(context).size.width > 768;

    int currentIndex = 0;
    for (int i = 0; i < _navItems.length; i++) {
      if (location.startsWith(_navItems[i].path)) {
        currentIndex = i;
        break;
      }
    }

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              extended: true,
              backgroundColor: navBg,
              selectedIndex: currentIndex,
              onDestinationSelected: (index) => context.go(_navItems[index].path),
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.anchor, color: Colors.blue[200], size: 28),
                    const SizedBox(width: 10),
                    const Text('HullWork',
                        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              trailing: Expanded(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(auth.user?['name'] ?? '',
                            style: const TextStyle(color: Colors.white70, fontSize: 14)),
                        const SizedBox(height: 4),
                        TextButton.icon(
                          onPressed: () => auth.signOut(),
                          icon: const Icon(Icons.logout, size: 18, color: Colors.white60),
                          label: const Text('Sign Out',
                              style: TextStyle(color: Colors.white60, fontSize: 14)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              destinations: _navItems.map((n) => NavigationRailDestination(
                icon: Icon(n.icon, color: Colors.white60),
                selectedIcon: Icon(n.icon, color: Colors.white),
                label: Text(n.label, style: const TextStyle(color: Colors.white70, fontSize: 14)),
              )).toList(),
              selectedIconTheme: const IconThemeData(color: Colors.white),
              unselectedIconTheme: const IconThemeData(color: Colors.white60),
              indicatorColor: Colors.white.withValues(alpha: 0.15),
            ),
            Expanded(child: child),
          ],
        ),
      );
    }

    // Mobile: drawer navigation
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.anchor, color: Colors.blue[200], size: 24),
            const SizedBox(width: 8),
            const Text('HullWork'),
          ],
        ),
        actions: [
          PopupMenuButton(
            icon: const Icon(Icons.account_circle),
            itemBuilder: (ctx) => [
              PopupMenuItem(
                enabled: false,
                child: Text(auth.user?['name'] ?? 'User'),
              ),
              PopupMenuItem(
                onTap: () => auth.signOut(),
                child: const Row(children: [
                  Icon(Icons.logout, size: 18),
                  SizedBox(width: 8),
                  Text('Sign Out'),
                ]),
              ),
            ],
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: navBg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(Icons.anchor, color: Colors.blue[200], size: 32),
                  const SizedBox(height: 8),
                  const Text('HullWork',
                      style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  Text(auth.user?['email'] ?? '',
                      style: const TextStyle(color: Colors.white70, fontSize: 13)),
                ],
              ),
            ),
            ..._navItems.map((n) => ListTile(
              leading: Icon(n.icon, color: location.startsWith(n.path) ? primaryColor : null),
              title: Text(n.label, style: TextStyle(
                  fontWeight: location.startsWith(n.path) ? FontWeight.w600 : null,
                  color: location.startsWith(n.path) ? primaryColor : null)),
              selected: location.startsWith(n.path),
              onTap: () {
                Navigator.pop(context);
                context.go(n.path);
              },
            )),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Sign Out'),
              onTap: () => auth.signOut(),
            ),
          ],
        ),
      ),
      body: child,
    );
  }
}
