import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../db.dart';
import '../main.dart';

/// Reports: sales by day, profit (sales margin - expenses), top products.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  late Future<_ReportData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_ReportData> _load() async {
    final db = DatabaseHelper.instance;
    final currency = await db.getSetting('currency', fallback: 'SDG');
    final now = DateTime.now();
    final today = DateFormat('yyyy-MM-dd').format(now);
    final weekAgo =
        DateFormat('yyyy-MM-dd').format(now.subtract(const Duration(days: 6)));
    final monthAgo =
        DateFormat('yyyy-MM-dd').format(now.subtract(const Duration(days: 29)));

    final todaySales = await db.sumSalesOn(today);
    final weekProfit = await db.profitBetween(weekAgo, today);
    final monthExpenses =
        await db.sumExpensesBetween(monthAgo, today);
    final byDay = await db.salesByDay(days: 7);
    final top = await db.topProducts(limit: 5);
    return _ReportData(
      currency: currency,
      todaySales: todaySales,
      weekProfit: weekProfit,
      monthExpenses: monthExpenses,
      byDay: byDay,
      top: top,
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        setState(() => _future = _load());
        await _future;
      },
      child: FutureBuilder<_ReportData>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('حدث خطأ: ${snap.error}'));
          }
          final d = snap.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SummaryCard(
                title: 'مبيعات اليوم',
                value: formatMoney(d.todaySales, d.currency),
                color: teal,
              ),
              _SummaryCard(
                title: 'ربح آخر 7 أيام (هامش البيع − المصروفات)',
                value: formatMoney(d.weekProfit, d.currency),
                color: navy,
              ),
              _SummaryCard(
                title: 'مصروفات آخر 30 يوماً',
                value: formatMoney(d.monthExpenses, d.currency),
                color: Colors.red,
              ),
              const SizedBox(height: 16),
              const Text(
                'المبيعات حسب اليوم',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (d.byDay.isEmpty)
                const Card(
                  child: ListTile(title: Text('لا توجد مبيعات بعد')),
                )
              else
                ...d.byDay.map((row) {
                  final day = row['day'] as String;
                  final total = (row['total'] as num).toDouble();
                  return Card(
                    child: ListTile(
                      title: Text(day),
                      trailing: Text(
                        formatMoney(total, d.currency),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 16),
              const Text(
                'أكثر المنتجات مبيعاً',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (d.top.isEmpty)
                const Card(
                  child: ListTile(title: Text('لا توجد مبيعات بعد')),
                )
              else
                ...d.top.map((row) {
                  final name = row['name'] as String;
                  final qty = (row['qty'] as num).toInt();
                  final revenue = (row['revenue'] as num).toDouble();
                  return Card(
                    child: ListTile(
                      title: Text(name),
                      subtitle: Text('الكمية المباعة: $qty'),
                      trailing: Text(
                        formatMoney(revenue, d.currency),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}

class _ReportData {
  final String currency;
  final double todaySales;
  final double weekProfit;
  final double monthExpenses;
  final List<Map<String, dynamic>> byDay;
  final List<Map<String, dynamic>> top;

  const _ReportData({
    required this.currency,
    required this.todaySales,
    required this.weekProfit,
    required this.monthExpenses,
    required this.byDay,
    required this.top,
  });
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(Icons.bar_chart, color: color),
        title: Text(title),
        trailing: Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
    );
  }
}
