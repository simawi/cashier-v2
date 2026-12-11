import 'package:flutter/material.dart';

import '../db.dart';

/// Settings (manager only): shop name, currency, phone, manager PIN change,
/// delete demo data.
class SettingsScreen extends StatefulWidget {
  final String role;
  const SettingsScreen({super.key, required this.role});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _shopC = TextEditingController();
  final _phoneC = TextEditingController();
  String _currency = 'SDG';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _shopC.dispose();
    _phoneC.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final db = DatabaseHelper.instance;
    final shop = await db.getSetting('shop_name', fallback: 'متجر MZ');
    final phone = await db.getSetting('phone', fallback: '');
    final currency = await db.getSetting('currency', fallback: 'SDG');
    if (!mounted) return;
    setState(() {
      _shopC.text = shop;
      _phoneC.text = phone;
      _currency = currency;
      _loading = false;
    });
  }

  Future<void> _save() async {
    final db = DatabaseHelper.instance;
    await db.setSetting('shop_name', _shopC.text.trim());
    await db.setSetting('phone', _phoneC.text.trim());
    await db.setSetting('currency', _currency);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم حفظ الإعدادات')),
    );
  }

  Future<void> _changePin() async {
    final oldC = TextEditingController();
    final newC = TextEditingController();
    final confirmC = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('تغيير رمز PIN للمدير'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: oldC,
              keyboardType: TextInputType.number,
              obscureText: true,
              decoration:
                  const InputDecoration(labelText: 'الرمز الحالي'),
            ),
            TextField(
              controller: newC,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              decoration:
                  const InputDecoration(labelText: 'الرمز الجديد'),
            ),
            TextField(
              controller: confirmC,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              decoration:
                  const InputDecoration(labelText: 'تأكيد الرمز الجديد'),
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
              final currentOk = await DatabaseHelper.instance
                  .checkPin('manager', oldC.text.trim());
              if (!currentOk) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('الرمز الحالي غير صحيح')),
                );
                return;
              }
              if (newC.text.trim().length < 4 ||
                  newC.text.trim() != confirmC.text.trim()) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('الرمز الجديد قصير أو غير مطابق للتأكيد'),
                  ),
                );
                return;
              }
              await DatabaseHelper.instance
                  .changePin('manager', newC.text.trim());
              if (context.mounted) Navigator.of(context).pop(true);
            },
            child: const Text('تغيير'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تغيير رمز PIN')),
      );
    }
  }

  Future<void> _clearDemoData() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('حذف بيانات العرض'),
        content: const Text(
          'سيتم حذف كل المنتجات والمبيعات والعملاء والمصروفات '
          'التجريبية نهائياً. هل أنت متأكد؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('حذف الكل', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await DatabaseHelper.instance.clearDemoData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حذف بيانات العرض')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'بيانات المتجر',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _shopC,
          decoration: const InputDecoration(labelText: 'اسم المتجر'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _phoneC,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'هاتف المتجر'),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _currency,
          decoration: const InputDecoration(labelText: 'العملة'),
          items: const [
            DropdownMenuItem(value: 'SDG', child: Text('جنيه سوداني (SDG)')),
            DropdownMenuItem(value: 'USD', child: Text('دولار (USD)')),
            DropdownMenuItem(value: 'EGP', child: Text('جنيه مصري (EGP)')),
          ],
          onChanged: (v) {
            if (v != null) setState(() => _currency = v);
          },
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _save,
            child: const Text('حفظ الإعدادات'),
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'الأمان',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _changePin,
            icon: const Icon(Icons.lock),
            label: const Text('تغيير رمز PIN للمدير'),
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'البيانات',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _clearDemoData,
            icon: const Icon(Icons.delete_forever, color: Colors.red),
            label: const Text(
              'حذف بيانات العرض التجريبية',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ),
        const SizedBox(height: 24),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'CASHIER v2 — الإصدار 1.0.0\n'
              'جميع البيانات محفوظة على جهازك فقط (بدون إنترنت).\n'
              'النسخة الاحتياطية السحابية اختيارية لاحقاً.',
              style: TextStyle(color: Colors.grey),
            ),
          ),
        ),
      ],
    );
  }
}
