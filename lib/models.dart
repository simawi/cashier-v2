/// Data models for CASHIER v2. Plain classes with toMap / fromMap.
/// All money values are in the shop currency (SDG by default).

class Product {
  final int? id;
  final String name;
  final double price;
  final double cost;
  final int stock;
  final String? barcode;
  final int lowStockAt;

  const Product({
    this.id,
    required this.name,
    required this.price,
    required this.cost,
    required this.stock,
    this.barcode,
    this.lowStockAt = 5,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'price': price,
        'cost': cost,
        'stock': stock,
        'barcode': barcode,
        'low_stock_at': lowStockAt,
      };

  factory Product.fromMap(Map<String, dynamic> m) => Product(
        id: m['id'] as int?,
        name: m['name'] as String,
        price: (m['price'] as num).toDouble(),
        cost: (m['cost'] as num).toDouble(),
        stock: m['stock'] as int,
        barcode: m['barcode'] as String?,
        lowStockAt: (m['low_stock_at'] as int?) ?? 5,
      );

  Product copyWith({
    int? id,
    String? name,
    double? price,
    double? cost,
    int? stock,
    String? barcode,
    int? lowStockAt,
  }) =>
      Product(
        id: id ?? this.id,
        name: name ?? this.name,
        price: price ?? this.price,
        cost: cost ?? this.cost,
        stock: stock ?? this.stock,
        barcode: barcode ?? this.barcode,
        lowStockAt: lowStockAt ?? this.lowStockAt,
      );
}

class Sale {
  final int? id;
  final String date; // ISO 'yyyy-MM-dd HH:mm:ss'
  final double total;
  final double discount;
  final String payment; // 'cash' or 'debt'
  final int? customerId;
  final String? customerName;

  const Sale({
    this.id,
    required this.date,
    required this.total,
    this.discount = 0,
    this.payment = 'cash',
    this.customerId,
    this.customerName,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'date': date,
        'total': total,
        'discount': discount,
        'payment': payment,
        'customer_id': customerId,
        'customer_name': customerName,
      };

  factory Sale.fromMap(Map<String, dynamic> m) => Sale(
        id: m['id'] as int?,
        date: m['date'] as String,
        total: (m['total'] as num).toDouble(),
        discount: (m['discount'] as num).toDouble(),
        payment: m['payment'] as String,
        customerId: m['customer_id'] as int?,
        customerName: m['customer_name'] as String?,
      );
}

class SaleItem {
  final int? id;
  final int saleId;
  final int productId;
  final String productName;
  final double price;
  final double cost;
  final int qty;

  const SaleItem({
    this.id,
    required this.saleId,
    required this.productId,
    required this.productName,
    required this.price,
    required this.cost,
    required this.qty,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'sale_id': saleId,
        'product_id': productId,
        'product_name': productName,
        'price': price,
        'cost': cost,
        'qty': qty,
      };

  factory SaleItem.fromMap(Map<String, dynamic> m) => SaleItem(
        id: m['id'] as int?,
        saleId: m['sale_id'] as int,
        productId: m['product_id'] as int,
        productName: m['product_name'] as String,
        price: (m['price'] as num).toDouble(),
        cost: (m['cost'] as num).toDouble(),
        qty: m['qty'] as int,
      );
}

class Customer {
  final int? id;
  final String name;
  final String phone;
  final double debt;

  const Customer({
    this.id,
    required this.name,
    this.phone = '',
    this.debt = 0,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'phone': phone,
        'debt': debt,
      };

  factory Customer.fromMap(Map<String, dynamic> m) => Customer(
        id: m['id'] as int?,
        name: m['name'] as String,
        phone: (m['phone'] as String?) ?? '',
        debt: (m['debt'] as num).toDouble(),
      );

  Customer copyWith({int? id, String? name, String? phone, double? debt}) =>
      Customer(
        id: id ?? this.id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        debt: debt ?? this.debt,
      );
}

class Expense {
  final int? id;
  final String title;
  final double amount;
  final String date; // ISO 'yyyy-MM-dd'
  final String? note;

  const Expense({
    this.id,
    required this.title,
    required this.amount,
    required this.date,
    this.note,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'amount': amount,
        'date': date,
        'note': note,
      };

  factory Expense.fromMap(Map<String, dynamic> m) => Expense(
        id: m['id'] as int?,
        title: m['title'] as String,
        amount: (m['amount'] as num).toDouble(),
        date: m['date'] as String,
        note: m['note'] as String?,
      );
}

/// One line in the POS cart (not stored directly; converted to SaleItem).
class CartLine {
  final Product product;
  int qty;

  CartLine({required this.product, this.qty = 1});

  double get lineTotal => product.price * qty;
}
