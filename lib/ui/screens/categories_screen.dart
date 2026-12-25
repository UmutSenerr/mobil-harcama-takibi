import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/default_categories.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/category_model.dart';
import '../../providers/category_provider.dart';
import '../../providers/sync_provider.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  TransactionType _activeType = TransactionType.expense;

  Future<void> _showCategoryDialog({CategoryModel? existing}) async {
    final nameController = TextEditingController(text: existing?.name ?? '');
    int selectedIconKey = existing?.iconKey ?? 1;
    int selectedColorValue =
        existing?.colorValue ?? AppPalette.categoryColors.first;
    TransactionType selectedType = existing?.type ?? _activeType;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text(
                existing == null ? 'Yeni Kategori' : 'Kategoriyi Düzenle',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (existing == null) ...[
                      SegmentedButton<TransactionType>(
                        segments: const [
                          ButtonSegment(
                            value: TransactionType.expense,
                            label: Text('Gider'),
                          ),
                          ButtonSegment(
                            value: TransactionType.income,
                            label: Text('Gelir'),
                          ),
                        ],
                        selected: {selectedType},
                        onSelectionChanged: (s) =>
                            setDialogState(() => selectedType = s.first),
                      ),
                      const SizedBox(height: 14),
                    ],
                    TextField(
                      controller: nameController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Kategori Adı',
                        hintText: 'Örn. Abonelikler, Kitap...',
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Renk',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: AppPalette.categoryColors.map((colorVal) {
                        final isSelected = colorVal == selectedColorValue;
                        return GestureDetector(
                          onTap: () => setDialogState(
                            () => selectedColorValue = colorVal,
                          ),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: Color(colorVal),
                              shape: BoxShape.circle,
                              border: isSelected
                                  ? Border.all(
                                      color: Theme.of(ctx).colorScheme.onSurface,
                                      width: 2.5,
                                    )
                                  : null,
                            ),
                            child: isSelected
                                ? const Icon(
                                    Icons.check,
                                    size: 16,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'İkon',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: AppIcons.byKey.entries.map((entry) {
                        final isSelected = entry.key == selectedIconKey;
                        return InkWell(
                          onTap: () =>
                              setDialogState(() => selectedIconKey = entry.key),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Color(selectedColorValue)
                                      .withValues(alpha: 0.18)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isSelected
                                    ? Color(selectedColorValue)
                                    : Theme.of(ctx).colorScheme.outlineVariant,
                              ),
                            ),
                            child: Icon(
                              entry.value,
                              size: 20,
                              color: isSelected
                                  ? Color(selectedColorValue)
                                  : Theme.of(ctx).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Vazgeç'),
                ),
                FilledButton(
                  onPressed: () {
                    if (nameController.text.trim().isEmpty) return;
                    Navigator.pop(ctx, true);
                  },
                  child: const Text('Kaydet'),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved == true && mounted) {
      final catProvider = context.read<CategoryProvider>();
      final syncProvider = context.read<SyncProvider>();
      if (existing == null) {
        await catProvider.addCategory(
          name: nameController.text.trim(),
          type: selectedType,
          iconKey: selectedIconKey,
          colorValue: selectedColorValue,
        );
      } else {
        await catProvider.updateCategory(
          existing.copyWith(
            name: nameController.text.trim(),
            iconKey: selectedIconKey,
            colorValue: selectedColorValue,
          ),
        );
      }
      await syncProvider.refreshPendingCount();
    }
    nameController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final catProvider = context.watch<CategoryProvider>();
    final syncProvider = context.read<SyncProvider>();
    final items = catProvider.byType(_activeType);

    return Scaffold(
      appBar: AppBar(title: const Text('Kategoriler')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCategoryDialog(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Yeni Kategori'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<TransactionType>(
                segments: const [
                  ButtonSegment(
                    value: TransactionType.expense,
                    label: Text('Gider Kategorileri'),
                  ),
                  ButtonSegment(
                    value: TransactionType.income,
                    label: Text('Gelir Kategorileri'),
                  ),
                ],
                selected: {_activeType},
                onSelectionChanged: (s) => setState(() => _activeType = s.first),
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final cat = items[index];
                return Card(
                  child: ListTile(
                    leading: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: cat.color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(cat.icon, color: cat.color),
                    ),
                    title: Text(
                      cat.name,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      cat.isDefault ? 'Varsayılan kategori' : 'Özel kategori',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Düzenle',
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          onPressed: () => _showCategoryDialog(existing: cat),
                        ),
                        if (!cat.isDefault)
                          IconButton(
                            tooltip: 'Sil',
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 20,
                              color: AppColors.expense,
                            ),
                            onPressed: () async {
                              await catProvider.deleteCategory(cat.id);
                              await syncProvider.refreshPendingCount();
                            },
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
