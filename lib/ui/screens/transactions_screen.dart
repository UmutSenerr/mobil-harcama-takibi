import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/category_model.dart';
import '../../data/models/transaction_model.dart';
import '../../providers/category_provider.dart';
import '../../providers/sync_provider.dart';
import '../../providers/transaction_provider.dart';
import '../widgets/month_selector.dart';
import '../widgets/transaction_form_sheet.dart';
import '../widgets/transaction_tile.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Map<String, List<TransactionModel>> _groupByDay(
    List<TransactionModel> items,
  ) {
    final Map<String, List<TransactionModel>> grouped = {};
    for (final tx in items) {
      final header = AppFormatters.relativeDayHeader(tx.date);
      grouped.putIfAbsent(header, () => []).add(tx);
    }
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final txProvider = context.watch<TransactionProvider>();
    final catProvider = context.watch<CategoryProvider>();
    final syncProvider = context.watch<SyncProvider>();

    final filtered = txProvider.filteredTransactions;
    final grouped = _groupByDay(filtered);

    return Scaffold(
      appBar: AppBar(
        title: const Text('İşlemler'),
        actions: [
          if (txProvider.hasActiveFilters)
            TextButton(
              onPressed: () {
                _searchController.clear();
                txProvider.clearFilters();
              },
              child: const Text('Temizle'),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              children: [
                Center(
                  child: MonthSelector(
                    month: txProvider.selectedMonth,
                    onPrevious: txProvider.previousMonth,
                    onNext: txProvider.nextMonth,
                  ),
                ),
                const SizedBox(height: 12),

                // Arama kutusu
                TextField(
                  controller: _searchController,
                  onChanged: txProvider.setSearchQuery,
                  decoration: InputDecoration(
                    hintText: 'İşlem veya not ara...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: txProvider.searchQuery.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              txProvider.setSearchQuery('');
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 10),

                // Tür + Kategori Filtre Çipleri
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        label: const Text('Tümü'),
                        selected: txProvider.typeFilter == null,
                        onSelected: (_) => txProvider.setTypeFilter(null),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: const Text('Gider'),
                        selected:
                            txProvider.typeFilter == TransactionType.expense,
                        onSelected: (_) => txProvider.setTypeFilter(
                          txProvider.typeFilter == TransactionType.expense
                              ? null
                              : TransactionType.expense,
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: const Text('Gelir'),
                        selected:
                            txProvider.typeFilter == TransactionType.income,
                        onSelected: (_) => txProvider.setTypeFilter(
                          txProvider.typeFilter == TransactionType.income
                              ? null
                              : TransactionType.income,
                        ),
                      ),
                      const SizedBox(width: 8),
                      ...catProvider.categories.map((cat) {
                        final selected = txProvider.categoryFilterId == cat.id;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            avatar: Icon(cat.icon, size: 16, color: cat.color),
                            label: Text(cat.name),
                            selected: selected,
                            onSelected: (_) => txProvider.setCategoryFilter(
                              selected ? null : cat.id,
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 46,
                            color: theme.colorScheme.onSurfaceVariant
                                .withValues(alpha: 0.5),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Eşleşen işlem bulunamadı',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Farklı bir ay veya filtre deneyebilirsiniz.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                    itemCount: grouped.length,
                    itemBuilder: (context, index) {
                      final header = grouped.keys.elementAt(index);
                      final dayItems = grouped[header]!;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
                            child: Text(
                              header,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          ...dayItems.map((tx) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: TransactionTile(
                                transaction: tx,
                                category: catProvider.findById(tx.categoryId),
                                onTap: () => TransactionFormSheet.show(
                                  context,
                                  existing: tx,
                                ),
                                onDelete: () async {
                                  await txProvider.deleteTransaction(tx.id);
                                  await syncProvider.refreshPendingCount();
                                },
                              ),
                            );
                          }),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
