import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../models/pantry_item.dart';
import '../providers/pantry_provider.dart';

const _units = ['кг', 'г', 'л', 'мл', 'број', 'пакет', 'кутија'];
const _categories = [
  'Млечни',
  'Месо',
  'Зеленчук',
  'Овошје',
  'Пијалоци',
  'Суви продукти',
  'Замрзнати',
  'Друго',
];

class AddItemSheet extends ConsumerStatefulWidget {
  final PantryItem? item;
  final bool isScanMode;

  const AddItemSheet({super.key, this.item, this.isScanMode = false});

  @override
  ConsumerState<AddItemSheet> createState() => _AddItemSheetState();
}

class _AddItemSheetState extends ConsumerState<AddItemSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;

  late String _selectedUnit;
  late String _selectedCategory;
  DateTime? _expiryDate;
  bool _isSaving = false;

  bool get _isEditing => widget.item != null && !widget.isScanMode;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _nameController = TextEditingController(text: item?.name ?? '');
    _quantityController = TextEditingController(
      text: item != null
          ? (item.quantity % 1 == 0
              ? item.quantity.toInt().toString()
              : item.quantity.toString())
          : '1',
    );
    _selectedUnit = item?.unit ?? _units[4];
    _selectedCategory = item?.category ?? _categories[7];
    _expiryDate = item?.expiryDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate ?? DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (picked != null) setState(() => _expiryDate = picked);
  }

  void _clearDate() => setState(() => _expiryDate = null);

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return;

    setState(() => _isSaving = true);

    try {
      final repo = ref.read(pantryRepositoryProvider);

      if (_isEditing) {
        final updated = widget.item!.copyWith(
          name: _nameController.text.trim(),
          quantity: double.tryParse(_quantityController.text) ?? 1,
          unit: _selectedUnit,
          category: _selectedCategory,
          expiryDate: _expiryDate,
        );
        await repo.updateItem(updated);
      } else {
        final newItem = PantryItem(
          id: '',
          userId: user.uid,
          name: _nameController.text.trim(),
          quantity: double.tryParse(_quantityController.text) ?? 1,
          unit: _selectedUnit,
          category: _selectedCategory,
          expiryDate: _expiryDate,
          createdAt: DateTime.now(),
        );
        await repo.addItem(newItem);
      }

      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Грешка при зачувување. Обиди се повторно'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _isEditing
                  ? 'Уреди производ'
                  : widget.isScanMode
                      ? 'Скениран производ'
                      : 'Додај производ',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Назив на производ',
                prefixIcon: Icon(Icons.inventory_2_outlined),
                border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Внеси назив' : null,
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _quantityController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Количина',
                      prefixIcon: Icon(Icons.scale_outlined),
                      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Внеси количина';
                      if (double.tryParse(v) == null) return 'Невалиден број';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedUnit,
                    decoration: const InputDecoration(
                      labelText: 'Единица',
                      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                    ),
                    items: _units
                        .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                        .toList(),
                    onChanged: (v) => setState(() => _selectedUnit = v!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            DropdownButtonFormField<String>(
              initialValue: _selectedCategory,
              decoration: const InputDecoration(
                labelText: 'Категорија',
                prefixIcon: Icon(Icons.category_outlined),
                border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
              ),
              items: _categories
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() => _selectedCategory = v!),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(
                      _expiryDate == null
                          ? 'Рок на траење (опционално)'
                          : 'Рок: ${_expiryDate!.day}.${_expiryDate!.month}.${_expiryDate!.year}',
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      foregroundColor: _expiryDate == null
                          ? Colors.grey
                          : const Color(0xFF2E7D32),
                    ),
                  ),
                ),
                if (_expiryDate != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: _clearDate,
                    icon: const Icon(Icons.clear, color: Colors.red),
                    tooltip: 'Отстрани рок',
                  ),
                ],
              ],
            ),
            const SizedBox(height: 20),

            FilledButton(
              onPressed: _isSaving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF2E7D32),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: _isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      _isEditing ? 'Зачувај промени' : 'Зачувај',
                      style: const TextStyle(fontSize: 16),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
