import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../../../features/pantry/models/pantry_item.dart';
import '../../../features/pantry/providers/expiry_notification_provider.dart';
import '../../../features/pantry/providers/pantry_provider.dart';
import '../../../features/pantry/screens/pantry_screen.dart';
import '../../../features/recipes/screens/recipes_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentIndex = 0;

  void _changeTab(int index) => setState(() => _currentIndex = index);

  @override
  Widget build(BuildContext context) {
    ref.watch(expiryNotificationProvider);

    final screens = [
      _DashboardTab(onTabChange: _changeTab),
      const _PantryTab(),
      const _RecipesTab(),
      const _ShoppingTab(),
    ];

    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        indicatorColor: const Color(0xFF2E7D32).withValues(alpha: 0.2),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard, color: Color(0xFF2E7D32)),
            label: 'Дома',
          ),
          NavigationDestination(
            icon: Icon(Icons.kitchen_outlined),
            selectedIcon: Icon(Icons.kitchen, color: Color(0xFF2E7D32)),
            label: 'Шпајз',
          ),
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu_outlined),
            selectedIcon: Icon(Icons.restaurant_menu, color: Color(0xFF2E7D32)),
            label: 'Рецепти',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_cart_outlined),
            selectedIcon: Icon(Icons.shopping_cart, color: Color(0xFF2E7D32)),
            label: 'Набавки',
          ),
        ],
      ),
      floatingActionButton: _currentIndex == 1
          ? FloatingActionButton(
              onPressed: () => context.push(AppRoutes.scanner),
              backgroundColor: const Color(0xFF2E7D32),
              child: const Icon(Icons.qr_code_scanner, color: Colors.white),
            )
          : null,
    );
  }
}

class _DashboardTab extends ConsumerWidget {
  final ValueChanged<int> onTabChange;

  const _DashboardTab({required this.onTabChange});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    final itemsAsync = user != null
        ? ref.watch(pantryItemsProvider(user.uid))
        : const AsyncValue<List>.data([]);

    final items = itemsAsync.valueOrNull ?? [];
    final total = items.length;
    final expiringSoon = items.where((i) => i.expiresSoon).length;
    final expired = items.where((i) => i.isExpired).length;
    final expiringSoonList = items.where((i) => i.expiresSoon).toList();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Здраво, ${user?.displayName?.split(' ').first ?? 'Корисник'}! 👋',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Text(
              'Што имаш дома денес?',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () => context.push(AppRoutes.profile),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: const Color(0xFF2E7D32),
                child: Text(
                  _profileInitials(user),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: itemsAsync.isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _SummaryCard(
                          title: 'Вкупно',
                          value: '$total',
                          subtitle: 'производи',
                          icon: Icons.inventory_2_outlined,
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _SummaryCard(
                          title: 'Истекуваат',
                          value: '$expiringSoon',
                          subtitle: 'наскоро',
                          icon: Icons.warning_amber_outlined,
                          color: Colors.orange,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _SummaryCard(
                          title: 'Истечени',
                          value: '$expired',
                          subtitle: 'производи',
                          icon: Icons.dangerous_outlined,
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    '⚠️ Истекуваат наскоро',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (expiringSoonList.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: Colors.orange.withValues(alpha: 0.3)),
                      ),
                      child: const Center(
                        child: Text(
                          'Нема производи кои истекуваат наскоро 🎉',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    )
                  else
                    ...expiringSoonList.map(
                      (item) => _ExpiringSoonTile(item: item),
                    ),
                  const SizedBox(height: 24),
                  const Text(
                    '⚡ Брзи акции',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _QuickActionCard(
                          icon: Icons.qr_code_scanner,
                          label: 'Скенирај',
                          color: const Color(0xFF2E7D32),
                          onTap: () => context.push(AppRoutes.scanner),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _QuickActionCard(
                          icon: Icons.restaurant_menu,
                          label: 'Рецепти',
                          color: Colors.orange,
                          onTap: () => onTabChange(2),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _QuickActionCard(
                          icon: Icons.store,
                          label: 'Продавници',
                          color: Colors.blue,
                          onTap: () => context.push(AppRoutes.nearbyStores),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}

String _profileInitials(User? user) {
  final name = user?.displayName?.trim() ?? '';
  if (name.isEmpty) return 'К';
  final parts = name.split(' ').where((p) => p.isNotEmpty).toList();
  if (parts.length == 1) return parts[0][0].toUpperCase();
  return (parts[0][0] + parts[1][0]).toUpperCase();
}

class _ExpiringSoonTile extends StatelessWidget {
  final dynamic item;

  const _ExpiringSoonTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final daysLeft = item.expiryDate!.difference(DateTime.now()).inDays;
    final label = daysLeft == 0
        ? 'Денес истекува!'
        : 'Уште $daysLeft ден${daysLeft == 1 ? '' : 'а'}';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded,
              color: Colors.orange, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              item.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            label,
            style: const TextStyle(
                color: Colors.orange,
                fontSize: 12,
                fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

class _PantryTab extends StatelessWidget {
  const _PantryTab();

  @override
  Widget build(BuildContext context) {
    return const PantryScreen();
  }
}

class _RecipesTab extends StatelessWidget {
  const _RecipesTab();

  @override
  Widget build(BuildContext context) {
    return const RecipesScreen();
  }
}

class _ShoppingTab extends ConsumerWidget {
  const _ShoppingTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    final itemsAsync = user != null
        ? ref.watch(pantryItemsProvider(user.uid))
        : const AsyncValue<List<PantryItem>>.data([]);

    final allItems = itemsAsync.valueOrNull ?? [];
    final needItems = allItems
        .where((i) => i.isExpired || i.expiresSoon)
        .toList()
      ..sort((a, b) {
        if (a.isExpired && !b.isExpired) return -1;
        if (!a.isExpired && b.isExpired) return 1;
        if (a.expiryDate != null && b.expiryDate != null) {
          return a.expiryDate!.compareTo(b.expiryDate!);
        }
        return 0;
      });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Набавки'),
      ),
      body: itemsAsync.isLoading
          ? const Center(child: CircularProgressIndicator())
          : needItems.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.shopping_cart_outlined,
                            size: 72, color: Colors.grey[300]),
                        const SizedBox(height: 16),
                        const Text(
                          'Нема потреба за набавки',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Сите производи во шпајзот се во ред 🎉',
                          style: TextStyle(color: Colors.grey),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline,
                              size: 15, color: Colors.grey[500]),
                          const SizedBox(width: 6),
                          Text(
                            'Производи кои треба да се набават',
                            style: TextStyle(
                                color: Colors.grey[600], fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                        itemCount: needItems.length,
                        itemBuilder: (ctx, i) =>
                            _ShoppingItemTile(item: needItems[i]),
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _ShoppingItemTile extends StatelessWidget {
  final PantryItem item;

  const _ShoppingItemTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final isExpired = item.isExpired;
    final color = isExpired ? Colors.red : Colors.orange;
    final label = isExpired
        ? 'Истечено'
        : () {
            final days =
                item.expiryDate!.difference(DateTime.now()).inDays;
            return days == 0
                ? 'Денес истекува'
                : 'Уште $days ден${days == 1 ? '' : 'а'}';
          }();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(
            isExpired ? Icons.remove_shopping_cart : Icons.add_shopping_cart,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 15),
                ),
                Text(
                  item.category,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              label,
              style: TextStyle(
                  fontSize: 11,
                  color: color,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 10, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
