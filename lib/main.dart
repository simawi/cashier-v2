import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'db.dart';
import 'screens/customers.dart';
import 'screens/dashboard.dart';
import 'screens/expenses.dart';
import 'screens/inventory.dart';
import 'screens/pos.dart';
import 'screens/products.dart';
import 'screens/reports.dart';
import 'screens/settings.dart';

/// CASHIER v2 — Arabic RTL point of sale for Sudanese shops.
/// Navy #10243D + teal #10B8B0, MZ branding, fully offline (sqflite).
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CashierApp());
}

const Color navy = Color(0xFF10243D);
const Color teal = Color(0xFF10B8B0);

class CashierApp extends StatelessWidget {
  const CashierApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CASHIER',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: navy,
          primary: navy,
          secondary: teal,
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F6F8),
        appBarTheme: const AppBarTheme(
          backgroundColor: navy,
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: teal,
          foregroundColor: Colors.white,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: navy,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          ),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const LoginScreen(),
    );
  }
}

String formatMoney(double value, String currency) {
  final fmt = NumberFormat('#,##0', 'ar');
  return '${fmt.format(value)} $currency';
}

String todayIso() => DateFormat('yyyy-MM-dd').format(DateTime.now());

// ------------------------------ login ------------------------------

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String _role = 'manager';
  final _pinController = TextEditingController();
  String? _error;
  bool _busy = false;
  String _shopName = 'CASHIER';

  @override
  void initState() {
    super.initState();
    DatabaseHelper.instance
        .getSetting('shop_name', fallback: 'CASHIER')
        .then((v) {
      if (mounted) setState(() => _shopName = v);
    });
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final pin = _pinController.text.trim();
    if (pin.isEmpty) {
      setState(() => _error = 'أدخل رمز PIN');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await DatabaseHelper.instance.checkPin(_role, pin);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      setState(() => _error = 'رمز PIN غير صحيح، حاول مرة أخرى');
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => HomeScreen(role: _role)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: navy,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'MZ',
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                      color: navy,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'CASHIER',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 4,
                  ),
                ),
                Text(
                  _shopName,
                  style: const TextStyle(color: Colors.white70, fontSize: 16),
                ),
                const SizedBox(height: 32),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'تسجيل الدخول',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: _role,
                          decoration: const InputDecoration(
                            labelText: 'الدور',
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'manager',
                              child: Text('مدير'),
                            ),
                            DropdownMenuItem(
                              value: 'employee',
                              child: Text('موظف'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _role = v);
                          },
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _pinController,
                          keyboardType: TextInputType.number,
                          obscureText: true,
                          maxLength: 6,
                          decoration: const InputDecoration(
                            labelText: 'رمز PIN',
                            counterText: '',
                          ),
                          onSubmitted: (_) => _login(),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            style: const TextStyle(color: Colors.red),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _busy ? null : _login,
                          child: _busy
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('دخول'),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'المدير الافتراضي: 1234 — الموظف الافتراضي: 1111\nغيّر الرمز من الإعدادات بعد أول دخول.',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------------------ home shell ------------------------------

class _NavItem {
  final String title;
  final IconData icon;
  final Widget Function(String role) build;
  final bool managerOnly;

  const _NavItem({
    required this.title,
    required this.icon,
    required this.build,
    this.managerOnly = false,
  });
}

final List<_NavItem> _navItems = [
  _NavItem(
    title: 'لوحة التحكم',
    icon: Icons.dashboard,
    build: (_) => const DashboardScreen(),
  ),
  _NavItem(
    title: 'نقطة البيع',
    icon: Icons.point_of_sale,
    build: (_) => const PosScreen(),
  ),
  _NavItem(
    title: 'المنتجات',
    icon: Icons.inventory_2,
    build: (_) => const ProductsScreen(),
  ),
  _NavItem(
    title: 'المخزون',
    icon: Icons.warehouse,
    build: (_) => const InventoryScreen(),
  ),
  _NavItem(
    title: 'العملاء والديون',
    icon: Icons.people,
    build: (_) => const CustomersScreen(),
  ),
  _NavItem(
    title: 'المصروفات',
    icon: Icons.money_off,
    build: (_) => const ExpensesScreen(),
    managerOnly: true,
  ),
  _NavItem(
    title: 'التقارير',
    icon: Icons.bar_chart,
    build: (_) => const ReportsScreen(),
    managerOnly: true,
  ),
  _NavItem(
    title: 'الإعدادات',
    icon: Icons.settings,
    build: (role) => SettingsScreen(role: role),
    managerOnly: true,
  ),
];

class HomeScreen extends StatefulWidget {
  final String role;
  const HomeScreen({super.key, required this.role});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  String _shopName = 'CASHIER';

  List<_NavItem> get _visibleItems => _navItems
      .where((i) => !i.managerOnly || widget.role == 'manager')
      .toList();

  @override
  void initState() {
    super.initState();
    DatabaseHelper.instance
        .getSetting('shop_name', fallback: 'CASHIER')
        .then((v) {
      if (mounted) setState(() => _shopName = v);
    });
  }

  void _logout() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _visibleItems;
    final current =
        items[_index >= items.length ? items.length - 1 : _index];
    return Scaffold(
      appBar: AppBar(
        title: Text('${current.title} — $_shopName'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'تسجيل الخروج',
            onPressed: _logout,
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: navy),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Text(
                    'MZ',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const Text(
                    'CASHIER',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 3,
                    ),
                  ),
                  Text(
                    widget.role == 'manager' ? 'مدير' : 'موظف',
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            for (var i = 0; i < items.length; i++)
              ListTile(
                leading: Icon(items[i].icon, color: navy),
                title: Text(items[i].title),
                selected: i == _index,
                onTap: () {
                  setState(() => _index = i);
                  Navigator.of(context).pop();
                },
              ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('تسجيل الخروج'),
              onTap: _logout,
            ),
          ],
        ),
      ),
      body: current.build(widget.role),
    );
  }
}
