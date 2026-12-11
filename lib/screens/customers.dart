import 'package:flutter/material.dart';

import '../db.dart';
import '../main.dart';
import '../models.dart';

/// Customers & debts: add customers, record a debt, pay off a debt.
class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  List<Customer> _customers = [];
  String _currency = 'SDG';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final db = DatabaseHelper.instance;
    final customers = await db.getCustomers();
    final currency = await db.getSetting('currency', fallback: 'SDG');
    if (!mounted) return;
    setState(() {
      _customers = customers;
      _currency = currency;
      _loading = false;
    });
  }

  Future<void> _addCustomer() async {
    final nameC = TextEditingController();
    final phoneC = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('إضافة عميل'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameC,
              decoration: const InputDecoration(labelText: 'اسم العميل'),
            ),
            TextField(
              controller: phoneC,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'الهاتف'),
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
              if (nameC.text.trim().isEmpty) return;
              await DatabaseHelper.instance.insertCustomer(
                Customer(name: nameC.text.trim(), phone: phoneC.text.trim()),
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

  /// Record a new debt (positive) or a payment (negative amount).
  Future<void> _changeDebt(Customer c, {required bool isPayment}) async {
    final amountC = TextEditingController();
    final amount = await showDialog<double>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(isPayment ? 'تسديد دين — ${c.name}' : 'إضافة دين — ${c.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('الدين الحالي: ${formatMoney(c.debt, _currency)}'),
            TextField(
              controller: amountC,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'المبلغ'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              final a = double.tryParse(amountC.text.trim());
              Navigator.of(context).pop(a);
            },
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
    if (amount == null || amount <= 0) return;
    final delta = isPayment ? -amount : amount;
    final newDebt = c.debt + delta;
    final updated =
        c.copyWith(debt: newDebt < 0 ? 0 : newDebt);
    await DatabaseHelper.instance.updateCustomer(updated);
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final total = _customers.fold<double>(0, (s, c) => s + c.debt);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Card(
            child: ListTile(
              leading: const Icon(Icons.people, color: navy),
              title: const Text('إجمالي الديون'),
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
          child: _customers.isEmpty
              ? const Center(child: Text('لا يوجد عملاء'))
              : ListView.builder(
                  itemCount: _customers.length,
                  itemBuilder: (context, i) {
                    final c = _customers[i];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: ListTile(
                        title: Text(c.name),
                        subtitle: Text(
                          '${c.phone.isEmpty ? 'بدون هاتف' : c.phone} — '
                          'الدين: ${formatMoney(c.debt, _currency)}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextButton(
                              onPressed: () =>
                                  _changeDebt(c, isPayment: true),
                              child: const Text('تسديد'),
                            ),
                            TextButton(
                              onPressed: () =>
                                  _changeDebt(c, isPayment: false),
                              child: const Text('إضافة دين'),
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
              onPressed: _addCustomer,
              icon: const Icon(Icons.person_add),
              label: const Text('إضافة عميل'),
            ),
          ),
        ),
      ],
    );
  }
}
