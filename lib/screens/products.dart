import 'package:flutter/material.dart';

import '../db.dart';
import '../main.dart';
import '../models.dart';

/// Products: add / edit / delete (name, price, cost, stock, barcode).
class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _searchController = TextEditingController();
  List<Product> _products = [];
  String _currency = 'SDG';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _reload({String query = ''}) async {
    final db = DatabaseHelper.instance;
    final products = await db.getProducts(query: query);
    final currency = await db.getSetting('currency', fallback: 'SDG');
    if (!mounted) return;
    setState(() {
      _products = products;
      _currency = currency;
      _loading = false;
    });
  }

  Future<void> _showForm({Product? product}) async {
    final nameC = TextEditingController(text: product?.name ?? '');
    final priceC = TextEditingController(
      text: product == null ? '' : product.price.toStringAsFixed(0),
    );
    final costC = TextEditingController(
      text: product == null ? '' : product.cost.toStringAsFixed(0),
    );
    final stockC = TextEditingController(
      text: product == null ? '0' : product.stock.toString(),
    );
    final barcodeC = TextEditingController(text: product?.barcode ?? '');
    final lowC = TextEditingController(
      text: product == null ? '5' : product.lowStockAt.toString(),
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(product == null ? 'إضافة منتج' : 'تعديل منتج'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameC,
                decoration: const InputDecoration(labelText: 'اسم المنتج'),
              ),
              TextField(
                controller: priceC,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'سعر البيع'),
              ),
              TextField(
                controller: costC,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'سعر التكلفة'),
              ),
              TextField(
                controller: stockC,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'الكمية'),
              ),
              TextField(
                controller: barcodeC,
                decoration:
                    const InputDecoration(labelText: 'باركود (اختياري)'),
              ),
              TextField(
                controller: lowC,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'حد التنبيه للمخزون المنخفض',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = nameC.text.trim();
              final price = double.tryParse(priceC.text.trim());
              final cost = double.tryParse(costC.text.trim());
              final stock = int.tryParse(stockC.text.trim());
              if (name.isEmpty || price == null || cost == null || stock == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('أكمل الاسم والسعر والتكلفة والكمية'),
                  ),
                );
                return;
              }
              final item = Product(
                id: product?.id,
                name: name,
                price: price,
                cost: cost,
                stock: stock,
                barcode: barcodeC.text.trim().isEmpty
                    ? null
                    : barcodeC.text.trim(),
                lowStockAt: int.tryParse(lowC.text.trim()) ?? 5,
              );
              if (product == null) {
                await DatabaseHelper.instance.insertProduct(item);
              } else {
                await DatabaseHelper.instance.updateProduct(item);
              }
              if (context.mounted) Navigator.of(context).pop(true);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (saved == true) _reload(query: _searchController.text);
  }

  Future<void> _delete(Product p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('حذف منتج'),
        content: Text('هل تريد حذف "${p.name}"؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await DatabaseHelper.instance.deleteProduct(p.id!);
      _reload(query: _searchController.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              labelText: 'ابحث عن منتج',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => _reload(query: v),
          ),
        ),
        Expanded(
          child: _products.isEmpty
              ? const Center(child: Text('لا توجد منتجات'))
              : ListView.builder(
                  itemCount: _products.length,
                  itemBuilder: (context, i) {
                    final p = _products[i];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: ListTile(
                        title: Text(p.name),
                        subtitle: Text(
                          'سعر: ${formatMoney(p.price, _currency)} — '
                          'تكلفة: ${formatMoney(p.cost, _currency)} — '
                          'مخزون: ${p.stock}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: navy),
                              onPressed: () => _showForm(product: p),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _delete(p),
                            ),
                          ],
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
