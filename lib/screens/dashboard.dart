import 'package:flutter/material.dart';

import '../db.dart';
import '../main.dart';
import '../models.dart';

/// Dashboard: today's sales, profit, low-stock alerts, quick stats.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<_DashboardData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_DashboardData> _load() async {
    final db = DatabaseHelper.instance;
    final today = todayIso();
    final currency = await db.getSetting('currency', fallback: 'SDG');
    final todaySales = await db.sumSalesOn(today);
    final profit = await db.profitBetween(today, today);
    final lowStock = await db.getLowStockProducts();
    final sales = await db.getSales(dayPrefix: today);
    final debts = await db.totalDebts();
    return _DashboardData(
      currency: currency,
      todaySales: todaySales,
      todayProfit: profit,
      todayCount: sales.length,
      lowStock: lowStock,
      totalDebts: debts,
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        setState(() => _future = _load());
        await _future;
      },
      child: FutureBuilder<_DashboardData>(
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
              Text(
                'مبيعات اليوم — ${todayIso()}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.6,
                children: [
                  _StatCard(
                    title: 'مبيعات اليوم',
                    value: formatMoney(d.todaySales, d.currency),
                    icon: Icons.attach_money,
                    color: teal,
                  ),
                  _StatCard(
                    title: 'ربح اليوم',
                    value: formatMoney(d.todayProfit, d.currency),
                    icon: Icons.trending_up,
                    color: navy,
                  ),
                  _StatCard(
                    title: 'عدد الفواتير',
                    value: '${d.todayCount}',
                    icon: Icons.receipt,
                    color: Colors.orange,
                  ),
                  _StatCard(
                    title: 'إجمالي الديون',
                    value: formatMoney(d.totalDebts, d.currency),
                    icon: Icons.people,
                    color: Colors.red,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                'تنبيهات المخزون المنخفض',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (d.lowStock.isEmpty)
                const Card(
                  child: ListTile(
                    leading: Icon(Icons.check_circle, color: Colors.green),
                    title: Text('لا توجد منتجات منخفضة المخزون'),
                  ),
                )
              else
                ...d.lowStock.map(
                  (p) => Card(
                    color: Colors.red.shade50,
                    child: ListTile(
                      leading: const Icon(
                        Icons.warning,
                        color: Colors.red,
                      ),
                      title: Text(p.name),
                      subtitle: Text(
                        'المتبقي: ${p.stock} — الحد الأدنى: ${p.lowStockAt}',
                      ),
                      trailing: Text(formatMoney(p.price, d.currency)),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              const Text(
                'اسحب للأسفل لتحديث البيانات',
                style: TextStyle(color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DashboardData {
  final String currency;
  final double todaySales;
  final double todayProfit;
  final int todayCount;
  final List<Product> lowStock;
  final double totalDebts;

  const _DashboardData({
    required this.currency,
    required this.todaySales,
    required this.todayProfit,
    required this.todayCount,
    required this.lowStock,
    required this.totalDebts,
  });
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 6),
            Text(title, style: const TextStyle(color: Colors.grey)),
            Text(
              value,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
