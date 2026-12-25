import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/category_model.dart';
import '../../providers/category_provider.dart';
import '../../providers/sync_provider.dart';
import '../../providers/transaction_provider.dart';
import '../widgets/month_selector.dart';
import '../widgets/transaction_form_sheet.dart';
import '../widgets/transaction_tile.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback onSeeAllTransactions;
  final VoidCallback onOpenAnalytics;

  const HomeScreen({
    super.key,
    required this.onSeeAllTransactions,
    required this.onOpenAnalytics,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final txProvider = context.watch<TransactionProvider>();
    final catProvider = context.watch<CategoryProvider>();
    final syncProvider = context.watch<SyncProvider>();

    final breakdown = txProvider.categoryBreakdown(
      month: txProvider.selectedMonth,
      type: TransactionType.expense,
    );
    final recent = txProvider.recentTransactions;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Harcama Takibi'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: _SyncStatusPill(syncProvider: syncProvider),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await txProvider.loadTransactions();
          await catProvider.loadCategories();
          await syncProvider.refreshPendingCount();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          children: [
            Center(
              child: MonthSelector(
                month: txProvider.selectedMonth,
                onPrevious: txProvider.previousMonth,
                onNext: txProvider.nextMonth,
              ),
            ),
            const SizedBox(height: 16),

            // Ana Bakiye Kartı
            _BalanceHeroCard(
              totalBalance: txProvider.totalBalance,
              monthIncome: txProvider.selectedMonthIncome,
              monthExpense: txProvider.selectedMonthExpense,
              monthNet: txProvider.selectedMonthNet,
            ),
            const SizedBox(height: 20),

            // Öne Çıkan Harcama Kategorileri
            if (breakdown.isNotEmpty) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'En Çok Harcananlar',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton(
                    onPressed: onOpenAnalytics,
                    child: const Text('Grafikler'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: breakdown.take(3).map((item) {
                      final cat = catProvider.findById(item.categoryId);
                      final color = cat?.color ?? AppColors.primary;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Icon(
                                  cat?.icon ?? Icons.category_outlined,
                                  size: 18,
                                  color: color,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    cat?.name ?? 'Diğer',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  AppFormatters.currency(item.total),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: (item.percentage / 100).clamp(0.0, 1.0),
                                minHeight: 6,
                                backgroundColor: color.withValues(alpha: 0.12),
                                valueColor: AlwaysStoppedAnimation(color),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Son İşlemler Başlığı
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Son İşlemler',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (recent.isNotEmpty)
                  TextButton(
                    onPressed: onSeeAllTransactions,
                    child: const Text('Tümünü Gör'),
                  ),
              ],
            ),
            const SizedBox(height: 8),

            if (recent.isEmpty)
              _EmptyHomeState(
                onAddTap: () => TransactionFormSheet.show(context),
                onSeedTap: () async {
                  await txProvider.seedSampleData();
                  await syncProvider.refreshPendingCount();
                },
              )
            else
              ...recent.map((tx) {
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
        ),
      ),
    );
  }
}

class _SyncStatusPill extends StatelessWidget {
  final SyncProvider syncProvider;

  const _SyncStatusPill({required this.syncProvider});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isCloud = syncProvider.isConfigured && syncProvider.isSignedIn;
    final label = isCloud ? 'Bulut Aktif' : 'Offline';
    final color = isCloud ? AppColors.income : theme.colorScheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isCloud ? Icons.cloud_done_outlined : Icons.offline_pin_outlined,
            size: 15,
            color: color,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _BalanceHeroCard extends StatelessWidget {
  final double totalBalance;
  final double monthIncome;
  final double monthExpense;
  final double monthNet;

  const _BalanceHeroCard({
    required this.totalBalance,
    required this.monthIncome,
    required this.monthExpense,
    required this.monthNet,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0F766E),
            Color(0xFF115E59),
            Color(0xFF134E4A),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Toplam Bakiye',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Aylık Net: ${AppFormatters.currencyCompact(monthNet)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            AppFormatters.currency(totalBalance),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _MiniStatBox(
                  icon: Icons.arrow_upward_rounded,
                  iconColor: const Color(0xFF6EE7B7),
                  label: 'Bu Ay Gelir',
                  amount: AppFormatters.currency(monthIncome),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MiniStatBox(
                  icon: Icons.arrow_downward_rounded,
                  iconColor: const Color(0xFFFCA5A5),
                  label: 'Bu Ay Gider',
                  amount: AppFormatters.currency(monthExpense),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStatBox extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String amount;

  const _MiniStatBox({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 15, color: iconColor),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  amount,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHomeState extends StatelessWidget {
  final VoidCallback onAddTap;
  final VoidCallback onSeedTap;

  const _EmptyHomeState({
    required this.onAddTap,
    required this.onSeedTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.account_balance_wallet_outlined,
              size: 48,
              color: theme.colorScheme.primary.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 12),
            Text(
              'Henüz işlem eklenmedi',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'İlk gelir veya giderini ekleyerek harcamalarını internetsiz olarak takip etmeye başla.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: onAddTap,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('İlk İşlemi Ekle'),
                ),
                OutlinedButton.icon(
                  onPressed: onSeedTap,
                  icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                  label: const Text('Örnek Veri Yükle'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
