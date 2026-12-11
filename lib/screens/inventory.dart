import 'package:flutter/material.dart';

import '../db.dart';
import '../main.dart';
import '../models.dart';

/// Inventory: stock list, add stock, low-stock alerts.
class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  List<Product> _products = [];
  String _currency = 'SDG';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final db = DatabaseHelper.instance;
    final products = await db.getProducts();
    final currency = await db.getSetting('currency', fallback: 'SDG');
    if (!mounted) return;
    setState(() {
      _products = products;
      _currency = currency;
      _loading = false;
    });
  }

  Future<void> _addStock(Product p) async {
    final qtyC = TextEditingController();
    final qty = await showDialog<int>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('إضافة مخزون — ${p.name}'),
        content: TextField(
          controller: qtyC,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'الكمية المضافة'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              final q = int.tryParse(qtyC.text.trim());
              Navigator.of(context).pop(q);
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
    if (qty != null && qty > 0) {
      await DatabaseHelper.instance.adjustStock(p.id!, qty);
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final low = _products.where((p) => p.stock <= p.lowStockAt).length;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Card(
            color: low > 0 ? Colors.red.shade50 : Colors.green.shade50,
            child: ListTile(
              leading: Icon(
                low > 0 ? Icons.warning : Icons.check_circle,
                color: low > 0 ? Colors.red : Colors.green,
              ),
              title: Text(
                low > 0
                    ? '$low منتجات منخفضة المخزون'
                    : 'كل المنتجات فوق حد التنبيه',
              ),
            ),
          ),
        ),
        Expanded(
          child: _products.isEmpty
              ? const Center(child: Text('لا توجد منتجات'))
              : ListView.builder(
                  itemCount: _products.length,
                  itemBuilder: (context, i) {
                    final p = _products[i];
                    final isLow = p.stock <= p.lowStockAt;
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              isLow ? Colors.red : teal,
                          child: Text(
                            '${p.stock}',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        title: Text(p.name),
                        subtitle: Text(
                          'سعر: ${formatMoney(p.price, _currency)} — '
                          'حد التنبيه: ${p.lowStockAt}',
                        ),
                        trailing: ElevatedButton(
                          onPressed: () => _addStock(p),
                          child: const Text('+ مخزون'),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
