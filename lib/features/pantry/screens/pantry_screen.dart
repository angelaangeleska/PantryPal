import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../models/pantry_item.dart';
import '../providers/pantry_provider.dart';
import 'add_item_sheet.dart';

const _categoryColors = <String, Color>{
  'Млечни': Color(0xFF1565C0),
  'Месо': Color(0xFFC62828),
  'Зеленчук': Color(0xFF2E7D32),
  'Овошје': Color(0xFFE65100),
  'Пијалоци': Color(0xFF6A1B9A),
  'Суви продукти': Color(0xFF4E342E),
  'Замрзнати': Color(0xFF00838F),
  'Друго': Color(0xFF546E7A),
};

class PantryScreen extends ConsumerStatefulWidget {
  const PantryScreen({super.key});

  @override
  ConsumerState<PantryScreen> createState() => _PantryScreenState();
}

class _PantryScreenState extends ConsumerState<PantryScreen> {
  String _search = '';

  void _openAddSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const AddItemSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Мојот Шпајз'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Додај рачно',
            onPressed: _openAddSheet,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Пребарај производи...',
                prefixIcon: const Icon(Icons.search, size: 20),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (v) => setState(() => _search = v.toLowerCase()),
            ),
          ),
        ),
      ),
      body: user == null
          ? const Center(child: Text('Најави се за да го видиш шпајзот'))
          : _PantryList(userId: user.uid, search: _search),
    );
  }
}

class _PantryList extends ConsumerWidget {
  final String userId;
  final String search;

  const _PantryList({required this.userId, required this.search});

  void _openEditSheet(BuildContext context, PantryItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AddItemSheet(item: item),
    );
  }

  Future<void> _deleteItem(BuildContext context, WidgetRef ref, PantryItem item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Избриши производ'),
        content: Text('Дали сакаш да го избришеш "${item.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Откажи'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Избриши'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ref
          .read(pantryRepositoryProvider)
          .deleteItem(userId: userId, itemId: item.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsAsync = ref.watch(pantryItemsProvider(userId));

    return itemsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Грешка: $e')),
      data: (items) {
        final filtered = search.isEmpty
            ? items
            : items
                .where((i) => i.name.toLowerCase().contains(search))
                .toList();

        if (filtered.isEmpty) {
          return _EmptyState(
            isEmpty: items.isEmpty,
            search: search,
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          itemCount: filtered.length,
          itemBuilder: (ctx, i) => _PantryItemCard(
            item: filtered[i],
            onDelete: () => _deleteItem(context, ref, filtered[i]),
            onEdit: () => _openEditSheet(context, filtered[i]),
          ),
        );
      },
    );
  }
}

class _PantryItemCard extends StatelessWidget {
  final PantryItem item;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  const _PantryItemCard({
    required this.item,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final categoryColor =
        _categoryColors[item.category] ?? const Color(0xFF546E7A);

    Color? expiryColor;
    String? expiryLabel;
    if (item.isExpired) {
      expiryColor = Colors.red;
      expiryLabel = 'Истечено';
    } else if (item.expiresSoon) {
      expiryColor = Colors.orange;
      final days = item.expiryDate!.difference(DateTime.now()).inDays;
      expiryLabel = days == 0 ? 'Денес!' : '$days ден${days == 1 ? '' : 'а'}';
    } else if (item.expiryDate != null) {
      expiryColor = Colors.green;
      expiryLabel =
          '${item.expiryDate!.day}.${item.expiryDate!.month}.${item.expiryDate!.year}';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(12),
        child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: 5,
              decoration: BoxDecoration(
                color: categoryColor,
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(12),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: categoryColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  item.category,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: categoryColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${item.quantity % 1 == 0 ? item.quantity.toInt() : item.quantity} ${item.unit}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (expiryLabel != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: expiryColor!.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                  color: expiryColor.withValues(alpha: 0.4)),
                            ),
                            child: Text(
                              expiryLabel,
                              style: TextStyle(
                                fontSize: 11,
                                color: expiryColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              size: 20, color: Colors.red),
                          onPressed: onDelete,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final bool isEmpty;
  final String search;

  const _EmptyState({required this.isEmpty, required this.search});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isEmpty ? Icons.kitchen_outlined : Icons.search_off,
              size: 72,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 16),
            Text(
              isEmpty
                  ? 'Шпајзот е празен'
                  : 'Нема резултати за "$search"',
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              isEmpty
                  ? 'Притисни + за да додадеш прв производ'
                  : 'Обиди се со друг термин за пребарување',
              style: const TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
