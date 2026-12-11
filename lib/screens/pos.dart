import 'package:flutter/material.dart';

import '../db.dart';
import '../main.dart';
import '../models.dart';

/// Point of sale: product grid/search, cart, discount, cash payment,
/// change calculation, save sale, receipt summary.
class PosScreen extends StatefulWidget {
  const PosScreen({super.key});

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  final _searchController = TextEditingController();
  final _discountController = TextEditingController(text: '0');
  final _cashController = TextEditingController();
  final Map<int, CartLine> _cart = {};
  List<Product> _products = [];
  List<Customer> _customers = [];
  String _currency = 'SDG';
  String _payment = 'cash';
  int? _selectedCustomerId;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _discountController.dispose();
    _cashController.dispose();
    super.dispose();
  }

  Future<void> _reload({String query = ''}) async {
    final db = DatabaseHelper.instance;
    final products = await db.getProducts(query: query);
    final customers = await db.getCustomers();
    final currency = await db.getSetting('currency', fallback: 'SDG');
    if (!mounted) return;
    setState(() {
      _products = products;
      _customers = customers;
      _currency = currency;
      _loading = false;
    });
  }

  double get _subtotal =>
      _cart.values.fold<double>(0, (s, l) => s + l.lineTotal);

  double get _discount =>
      double.tryParse(_discountController.text.trim()) ?? 0;

  double get _total {
    final value = _subtotal - _discount;
    return value < 0 ? 0 : value;
  }

  void _addToCart(Product p) {
    if (p.stock <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${p.name} غير متوفر في المخزون')),
      );
      return;
    }
    setState(() {
      final line = _cart[p.id];
      if (line == null) {
        _cart[p.id!] = CartLine(product: p, qty: 1);
      } else if (line.qty < p.stock) {
        line.qty += 1;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('الكمية المتوفرة من ${p.name} هي ${p.stock}')),
        );
      }
    });
  }

  Future<void> _checkout() async {
    if (_cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('السلة فارغة')),
      );
      return;
    }
    if (_payment == 'debt' && _selectedCustomerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اختر عميلاً لبيع بالدين')),
      );
      return;
    }
    final cash = double.tryParse(_cashController.text.trim());
    if (_payment == 'cash' &&
        _cashController.text.trim().isNotEmpty &&
        (cash == null || cash < _total)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('المبلغ المستلم أقل من الإجمالي')),
      );
      return;
    }
    final change =
        (_payment == 'cash' && cash != null) ? cash - _total : 0.0;
    final customer = _selectedCustomerId == null
        ? null
        : _customers.firstWhere((c) => c.id == _selectedCustomerId);

    await DatabaseHelper.instance.insertSale(
      lines: _cart.values.toList(),
      discount: _discount,
      payment: _payment,
      customerId: _selectedCustomerId,
      customerName: customer?.name,
    );
    final linesSnapshot = _cart.values
        .map((l) => '${l.product.name} × ${l.qty} = ${formatMoney(l.lineTotal, _currency)}')
        .join('\n');
    final totalSnapshot = _total;
    setState(() {
      _cart.clear();
      _discountController.text = '0';
      _cashController.clear();
      _selectedCustomerId = null;
      _payment = 'cash';
    });
    await _reload();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('إيصال — تم حفظ البيع'),
        content: SingleChildScrollView(
          child: Text(
            '$linesSnapshot\n\n'
            'الإجمالي: ${formatMoney(totalSnapshot, _currency)}\n'
            'طريقة الدفع: ${_payment == 'cash' ? 'نقداً' : 'دين (${customer?.name ?? ''})'}\n'
            '${_payment == 'cash' && cash != null ? 'المستلم: ${formatMoney(cash, _currency)}\nالباقي: ${formatMoney(change, _currency)}' : ''}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('تم'),
          ),
        ],
      ),
    );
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
            decoration: InputDecoration(
              labelText: 'ابحث عن منتج أو باركود',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _searchController.clear();
                  _reload();
                },
              ),
            ),
            onChanged: (v) => _reload(query: v),
          ),
        ),
        Expanded(
          child: _products.isEmpty
              ? const Center(child: Text('لا توجد منتجات — أضف منتجات أولاً'))
              : GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 1.5,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: _products.length,
                  itemBuilder: (context, i) {
                    final p = _products[i];
                    final out = p.stock <= 0;
                    return InkWell(
                      onTap: () => _addToCart(p),
                      child: Card(
                        color: out ? Colors.grey.shade200 : null,
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                p.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                formatMoney(p.price, _currency),
                                style: const TextStyle(
                                  color: teal,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                out
                                    ? 'غير متوفر'
                                    : 'متوفر: ${p.stock}',
                                style: TextStyle(
                                  color: out ? Colors.red : Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
        const Divider(height: 1),
        Container(
          color: Colors.white,
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_cart.isEmpty)
                const Text('السلة فارغة — اضغط على منتج لإضافته')
              else
                SizedBox(
                  height: 120,
                  child: ListView(
                    children: _cart.values.map((line) {
                      return Row(
                        children: [
                          Expanded(child: Text(line.product.name)),
                          IconButton(
                            icon: const Icon(Icons.remove),
                            onPressed: () {
                              setState(() {
                                if (line.qty > 1) {
                                  line.qty -= 1;
                                } else {
                                  _cart.remove(line.product.id);
                                }
                              });
                            },
                          ),
                          Text('${line.qty}'),
                          IconButton(
                            icon: const Icon(Icons.add),
                            onPressed: () {
                              if (line.qty < line.product.stock) {
                                setState(() => line.qty += 1);
                              }
                            },
                          ),
                          SizedBox(
                            width: 90,
                            child: Text(
                              formatMoney(line.lineTotal, _currency),
                              textAlign: TextAlign.left,
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _discountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'خصم'),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _cashController,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'المبلغ المستلم'),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _payment,
                      decoration:
                          const InputDecoration(labelText: 'طريقة الدفع'),
                      items: const [
                        DropdownMenuItem(value: 'cash', child: Text('نقداً')),
                        DropdownMenuItem(value: 'debt', child: Text('دين')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _payment = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (_payment == 'debt')
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: _selectedCustomerId,
                        decoration:
                            const InputDecoration(labelText: 'العميل'),
                        items: _customers
                            .map((c) => DropdownMenuItem<int>(
                                  value: c.id,
                                  child: Text(c.name),
                                ))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _selectedCustomerId = v),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'الإجمالي: ${formatMoney(_total, _currency)}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _checkout,
                    icon: const Icon(Icons.check),
                    label: const Text('إتمام البيع'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
