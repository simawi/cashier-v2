import 'package:flutter/material.dart';

import '../db.dart';
import '../main.dart';
import '../models.dart';

/// Expenses: add / list / delete.
class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  List<Expense> _expenses = [];
  String _currency = 'SDG';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final db = DatabaseHelper.instance;
    final expenses = await db.getExpenses();
    final currency = await db.getSetting('currency', fallback: 'SDG');
    if (!mounted) return;
    setState(() {
      _expenses = expenses;
      _currency = currency;
      _loading = false;
    });
  }

  Future<void> _addExpense() async {
    final titleC = TextEditingController();
    final amountC = TextEditingController();
    final noteC = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('إضافة مصروف'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleC,
              decoration: const InputDecoration(labelText: 'عنوان المصروف'),
            ),
            TextField(
              controller: amountC,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'المبلغ'),
            ),
            TextField(
              controller: noteC,
              decoration:
                  const InputDecoration(labelText: 'ملاحظة (اختياري)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(amountC.text.trim());
              if (titleC.text.trim().isEmpty || amount == null) return;
              await DatabaseHelper.instance.insertExpense(
                Expense(
                  title: titleC.text.trim(),
                  amount: amount,
                  date: todayIso(),
                  note: noteC.text.trim().isEmpty ? null : noteC.text.trim(),
                ),
              );
              if (context.mounted) Navigator.of(context).pop(true);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (saved == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final total = _expenses.fold<double>(0, (s, e) => s + e.amount);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Card(
            child: ListTile(
              leading: const Icon(Icons.money_off, color: Colors.red),
              title: const Text('إجمالي المصروفات'),
              trailing: Text(
                formatMoney(total, _currency),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: _expenses.isEmpty
              ? const Center(child: Text('لا توجد مصروفات'))
              : ListView.builder(
                  itemCount: _expenses.length,
                  itemBuilder: (context, i) {
                    final e = _expenses[i];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: ListTile(
                        title: Text(e.title),
                        subtitle: Text(
                          '${e.date}${e.note == null ? '' : ' — ${e.note}'}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(formatMoney(e.amount, _currency)),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () async {
                                await DatabaseHelper.instance
                                    .deleteExpense(e.id!);
                                _reload();
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _addExpense,
              icon: const Icon(Icons.add),
              label: const Text('إضافة مصروف'),
            ),
          ),
        ),
      ],
    );
  }
}
