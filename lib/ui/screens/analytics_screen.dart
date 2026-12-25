import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/category_model.dart';
import '../../providers/category_provider.dart';
import '../../providers/transaction_provider.dart';
import '../widgets/charts/category_pie_chart.dart';
import '../widgets/charts/monthly_bar_chart.dart';
import '../widgets/charts/spending_line_chart.dart';
import '../widgets/month_selector.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  TransactionType _selectedType = TransactionType.expense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final txProvider = context.watch<TransactionProvider>();
    final catProvider = context.watch<CategoryProvider>();

    final breakdown = txProvider.categoryBreakdown(
      month: txProvider.selectedMonth,
      type: _selectedType,
    );
    final monthlyComparison = txProvider.lastMonthsComparison(
      endMonth: txProvider.selectedMonth,
      count: 6,
    );
    final dailyTrend = txProvider.dailyTrend(
      month: txProvider.selectedMonth,
      type: _selectedType,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('İstatistikler')),
      body: ListView(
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

          // Özet 3'lü KPI
          Row(
            children: [
              Expanded(
                child: _KpiTile(
                  label: 'Gelir',
                  value: AppFormatters.currencyCompact(
                    txProvider.selectedMonthIncome,
                  ),
                  color: AppColors.income,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _KpiTile(
                  label: 'Gider',
                  value: AppFormatters.currencyCompact(
                    txProvider.selectedMonthExpense,
                  ),
                  color: AppColors.expense,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _KpiTile(
                  label: 'Net',
                  value: AppFormatters.currencyCompact(
                    txProvider.selectedMonthNet,
                  ),
                  color: txProvider.selectedMonthNet >= 0
                      ? AppColors.primary
                      : AppColors.expense,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Gider / Gelir Geçişi
          SegmentedButton<TransactionType>(
            segments: const [
              ButtonSegment(
                value: TransactionType.expense,
                label: Text('Gider Analizi'),
                icon: Icon(Icons.trending_down_rounded),
              ),
              ButtonSegment(
                value: TransactionType.income,
                label: Text('Gelir Analizi'),
                icon: Icon(Icons.trending_up_rounded),
              ),
            ],
            selected: {_selectedType},
            onSelectionChanged: (set) =>
                setState(() => _selectedType = set.first),
          ),
          const SizedBox(height: 16),

          // 1. Kategori Dağılımı (Halka Grafik)
          _ChartCard(
            title: 'Kategori Dağılımı',
            subtitle: _selectedType == TransactionType.expense
                ? 'Seçili aydaki giderlerin kategorilere göre payı'
                : 'Seçili aydaki gelirlerin kategorilere göre payı',
            child: CategoryPieChart(
              items: breakdown,
              findCategory: catProvider.findById,
              emptyMessage: _selectedType == TransactionType.expense
                  ? 'Bu ay gider kaydı bulunmuyor.'
                  : 'Bu ay gelir kaydı bulunmuyor.',
            ),
          ),
          const SizedBox(height: 16),

          // 2. Aylık Gelir-Gider Karşılaştırması (Çubuk Grafik)
          _ChartCard(
            title: 'Aylık Gelir - Gider Karşılaştırması',
            subtitle: 'Son 6 ayın toplam gelir ve gider dengesi',
            child: MonthlyBarChart(summaries: monthlyComparison),
          ),
          const SizedBox(height: 16),

          // 3. Zaman İçi Trend (Çizgi Grafik)
          _ChartCard(
            title: _selectedType == TransactionType.expense
                ? 'Günlük Harcama Trendi'
                : 'Günlük Gelir Trendi',
            subtitle: 'Seçili ay boyunca gün bazlı hareketler',
            child: SpendingLineChart(
              points: dailyTrend,
              lineColor: _selectedType == TransactionType.expense
                  ? theme.colorScheme.primary
                  : AppColors.income,
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _KpiTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const _ChartCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}
