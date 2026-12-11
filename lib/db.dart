import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// Local SQLite database. Everything works offline.
/// PINs are stored only as SHA-256 hashes, never in plain text.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const String _dbName = 'cashier_v2.db';
  static const int _dbVersion = 1;

  /// Salt is fixed and public; it only stops trivial rainbow-table lookups.
  /// The PIN itself is never stored.
  static String hashPin(String pin) {
    final bytes = utf8.encode('mz-cashier::$pin');
    return sha256.convert(bytes).toString();
  }

  Database? _db;

  Future<Database> get database async {
    final existing = _db;
    if (existing != null) return existing;
    final path = p.join(await getDatabasesPath(), _dbName);
    final db = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
    );
    _db = db;
    await _seedIfNeeded(db);
    return db;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        price REAL NOT NULL,
        cost REAL NOT NULL,
        stock INTEGER NOT NULL DEFAULT 0,
        barcode TEXT,
        low_stock_at INTEGER NOT NULL DEFAULT 5
      )
    ''');
    await db.execute('''
      CREATE TABLE sales (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        total REAL NOT NULL,
        discount REAL NOT NULL DEFAULT 0,
        payment TEXT NOT NULL DEFAULT 'cash',
        customer_id INTEGER,
        customer_name TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE sale_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sale_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        product_name TEXT NOT NULL,
        price REAL NOT NULL,
        cost REAL NOT NULL,
        qty INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE customers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT NOT NULL DEFAULT '',
        debt REAL NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        note TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE users (
        role TEXT PRIMARY KEY,
        pin_hash TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  // ---------- seeding (first run only) ----------

  Future<void> _seedIfNeeded(Database db) async {
    final users = await db.query('users');
    if (users.isEmpty) {
      // Default PINs. Change them in Settings (manager only).
      // Manager: 1234 — Employee: 1111
      await db.insert('users', {
        'role': 'manager',
        'pin_hash': hashPin('1234'),
      });
      await db.insert('users', {
        'role': 'employee',
        'pin_hash': hashPin('1111'),
      });
    }

    final settings = await db.query('settings');
    if (settings.isEmpty) {
      await db.insert('settings', {
        'key': 'shop_name',
        'value': 'متجر MZ',
      });
      await db.insert('settings', {
        'key': 'currency',
        'value': 'SDG',
      });
      await db.insert('settings', {'key': 'phone', 'value': ''});
      await db.insert('settings', {
        'key': 'seeded',
        'value': '0',
      });
    }

    final seededRow = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: ['seeded'],
    );
    final seeded = seededRow.isNotEmpty && seededRow.first['value'] == '1';
    if (seeded) return;

    // Demo data, clearly marked as starter data the owner can delete
    // from Settings ("حذف بيانات العرض"). Prices are SDG demo prices only.
    final demoProducts = <Product>[
      const Product(name: 'سكر 1 كجم', price: 3500, cost: 3000, stock: 40),
      const Product(name: 'أرز 1 كجم', price: 4000, cost: 3400, stock: 25),
      const Product(name: 'زيت 1 لتر', price: 6500, cost: 5500, stock: 18),
      const Product(name: 'شاي 100 جم', price: 2500, cost: 2000, stock: 30),
      const Product(name: 'صابون غسيل', price: 1200, cost: 900, stock: 50),
      const Product(name: 'صلصة طماطم 400 جم', price: 1800, cost: 1400, stock: 3),
      const Product(name: 'دقيق 1 كجم', price: 3000, cost: 2500, stock: 22),
      const Product(name: 'عدس 1 كجم', price: 4500, cost: 3800, stock: 12),
    ];
    for (final product in demoProducts) {
      await db.insert('products', product.toMap());
    }
    await db.insert('customers', {
      'name': 'عميل تجريبي',
      'phone': '',
      'debt': 0.0,
    });

    // One demo sale from today, so the dashboard is not empty.
    final now = DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());
    final saleId = await db.insert('sales', {
      'date': now,
      'total': 7000.0,
      'discount': 0.0,
      'payment': 'cash',
      'customer_id': null,
      'customer_name': null,
    });
    await db.insert('sale_items', {
      'sale_id': saleId,
      'product_id': 1,
      'product_name': 'سكر 1 كجم',
      'price': 3500.0,
      'cost': 3000.0,
      'qty': 2,
    });

    await db.update(
      'settings',
      {'value': '1'},
      where: 'key = ?',
      whereArgs: ['seeded'],
    );
  }

  /// Deletes all business data (products, sales, customers, expenses)
  /// and re-seeds nothing. Users and settings are kept.
  Future<void> clearDemoData() async {
    final db = await database;
    await db.delete('sale_items');
    await db.delete('sales');
    await db.delete('products');
    await db.delete('customers');
    await db.delete('expenses');
    await db.update(
      'settings',
      {'value': '1'},
      where: 'key = ?',
      whereArgs: ['seeded'],
    );
  }

  // ---------- settings ----------

  Future<String> getSetting(String key, {String fallback = ''}) async {
    final db = await database;
    final rows = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [key],
    );
    if (rows.isEmpty) return fallback;
    return rows.first['value'] as String;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------- users / PIN ----------

  Future<bool> checkPin(String role, String pin) async {
    final db = await database;
    final rows = await db.query(
      'users',
      where: 'role = ?',
      whereArgs: [role],
    );
    if (rows.isEmpty) return false;
    return rows.first['pin_hash'] == hashPin(pin);
  }

  Future<void> changePin(String role, String newPin) async {
    final db = await database;
    await db.update(
      'users',
      {'pin_hash': hashPin(newPin)},
      where: 'role = ?',
      whereArgs: [role],
    );
  }

  // ---------- products ----------

  Future<List<Product>> getProducts({String query = ''}) async {
    final db = await database;
    final rows = await db.query('products', orderBy: 'name ASC');
    final all = rows.map(Product.fromMap).toList();
    if (query.trim().isEmpty) return all;
    final q = query.trim();
    return all
        .where((p) =>
            p.name.contains(q) || (p.barcode ?? '').contains(q))
        .toList();
  }

  Future<List<Product>> getLowStockProducts() async {
    final products = await getProducts();
    return products.where((p) => p.stock <= p.lowStockAt).toList();
  }

  Future<int> insertProduct(Product product) async {
    final db = await database;
    return db.insert('products', product.toMap());
  }

  Future<void> updateProduct(Product product) async {
    final db = await database;
    await db.update(
      'products',
      product.toMap(),
      where: 'id = ?',
      whereArgs: [product.id],
    );
  }

  Future<void> deleteProduct(int id) async {
    final db = await database;
    await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> adjustStock(int productId, int delta) async {
    final db = await database;
    await db.rawUpdate(
      'UPDATE products SET stock = stock + ? WHERE id = ?',
      [delta, productId],
    );
  }

  // ---------- sales ----------

  Future<int> insertSale({
    required List<CartLine> lines,
    required double discount,
    required String payment,
    int? customerId,
    String? customerName,
  }) async {
    final db = await database;
    final subtotal =
        lines.fold<double>(0, (sum, l) => sum + l.lineTotal);
    final total = subtotal - discount;
    final now = DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());

    return db.transaction<int>((txn) async {
      final saleId = await txn.insert('sales', {
        'date': now,
        'total': total,
        'discount': discount,
        'payment': payment,
        'customer_id': customerId,
        'customer_name': customerName,
      });
      for (final line in lines) {
        await txn.insert('sale_items', {
          'sale_id': saleId,
          'product_id': line.product.id,
          'product_name': line.product.name,
          'price': line.product.price,
          'cost': line.product.cost,
          'qty': line.qty,
        });
        await txn.rawUpdate(
          'UPDATE products SET stock = stock - ? WHERE id = ?',
          [line.qty, line.product.id],
        );
      }
      if (payment == 'debt' && customerId != null) {
        await txn.rawUpdate(
          'UPDATE customers SET debt = debt + ? WHERE id = ?',
          [total, customerId],
        );
      }
      return saleId;
    });
  }

  Future<List<Sale>> getSales({String? dayPrefix}) async {
    final db = await database;
    final rows = await db.query(
      'sales',
      where: dayPrefix == null ? null : 'date LIKE ?',
      whereArgs: dayPrefix == null ? null : ['$dayPrefix%'],
      orderBy: 'date DESC',
    );
    return rows.map(Sale.fromMap).toList();
  }

  Future<List<SaleItem>> getSaleItems(int saleId) async {
    final db = await database;
    final rows = await db.query(
      'sale_items',
      where: 'sale_id = ?',
      whereArgs: [saleId],
    );
    return rows.map(SaleItem.fromMap).toList();
  }

  Future<double> sumSalesOn(String dayPrefix) async {
    final sales = await getSales(dayPrefix: dayPrefix);
    return sales.fold<double>(0, (sum, s) => sum + s.total);
  }

  /// Gross profit for a day range: sum((price - cost) * qty) - expenses.
  Future<double> profitBetween(String fromDay, String toDay) async {
    final db = await database;
    final items = await db.rawQuery('''
      SELECT si.price AS price, si.cost AS cost, si.qty AS qty
      FROM sale_items si
      JOIN sales s ON s.id = si.sale_id
      WHERE date(s.date) >= ? AND date(s.date) <= ?
    ''', [fromDay, toDay]);
    double gross = 0;
    for (final row in items) {
      final price = (row['price'] as num).toDouble();
      final cost = (row['cost'] as num).toDouble();
      final qty = (row['qty'] as num).toInt();
      gross += (price - cost) * qty;
    }
    final expenses = await db.rawQuery(
      'SELECT SUM(amount) AS total FROM expenses WHERE date >= ? AND date <= ?',
      [fromDay, toDay],
    );
    final expenseTotal =
        (expenses.first['total'] as num?)?.toDouble() ?? 0;
    return gross - expenseTotal;
  }

  Future<List<Map<String, dynamic>>> topProducts({int limit = 5}) async {
    final db = await database;
    return db.rawQuery('''
      SELECT product_name AS name, SUM(qty) AS qty,
             SUM(price * qty) AS revenue
      FROM sale_items
      GROUP BY product_name
      ORDER BY qty DESC
      LIMIT ?
    ''', [limit]);
  }

  Future<List<Map<String, dynamic>>> salesByDay({int days = 7}) async {
    final db = await database;
    return db.rawQuery('''
      SELECT substr(date, 1, 10) AS day, SUM(total) AS total
      FROM sales
      GROUP BY day
      ORDER BY day DESC
      LIMIT ?
    ''', [days]);
  }

  // ---------- customers & debts ----------

  Future<List<Customer>> getCustomers() async {
    final db = await database;
    final rows = await db.query('customers', orderBy: 'name ASC');
    return rows.map(Customer.fromMap).toList();
  }

  Future<int> insertCustomer(Customer customer) async {
    final db = await database;
    return db.insert('customers', customer.toMap());
  }

  Future<void> updateCustomer(Customer customer) async {
    final db = await database;
    await db.update(
      'customers',
      customer.toMap(),
      where: 'id = ?',
      whereArgs: [customer.id],
    );
  }

  Future<void> deleteCustomer(int id) async {
    final db = await database;
    await db.delete('customers', where: 'id = ?', whereArgs: [id]);
  }

  Future<double> totalDebts() async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT SUM(debt) AS total FROM customers',
    );
    return (rows.first['total'] as num?)?.toDouble() ?? 0;
  }

  // ---------- expenses ----------

  Future<List<Expense>> getExpenses() async {
    final db = await database;
    final rows = await db.query('expenses', orderBy: 'date DESC');
    return rows.map(Expense.fromMap).toList();
  }

  Future<int> insertExpense(Expense expense) async {
    final db = await database;
    return db.insert('expenses', expense.toMap());
  }

  Future<void> deleteExpense(int id) async {
    final db = await database;
    await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  Future<double> sumExpensesBetween(String fromDay, String toDay) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT SUM(amount) AS total FROM expenses WHERE date >= ? AND date <= ?',
      [fromDay, toDay],
    );
    return (rows.first['total'] as num?)?.toDouble() ?? 0;
  }
}
