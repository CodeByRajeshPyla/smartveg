import 'package:flutter/material.dart';

import '../services/bill_store.dart';
import '../services/sales_db.dart';
import '../services/scale_service.dart';
import '../utils/money.dart';
import 'paid_screen.dart';

// The current bill: check the items, remove mistakes, mark it paid.
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    bill.addListener(_onBillChanged);
  }

  @override
  void dispose() {
    bill.removeListener(_onBillChanged);
    super.dispose();
  }

  void _onBillChanged() {
    setState(() {});
  }

  Future<void> _markPaid() async {
    setState(() => _saving = true);
    final total = bill.totalPaise;
    final count = bill.items.length;
    try {
      await salesDb.saveBill(List.of(bill.items), total);
    } catch (e) {
      setState(() => _saving = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save the bill. Try again.')),
      );
      return;
    }
    bill.clear();
    scale.tare(); // ready for the next customer
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => PaidScreen(totalPaise: total, itemCount: count),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cart'),
        centerTitle: true,
        backgroundColor: const Color(0xFF0F766E),
        foregroundColor: Colors.white,
      ),
      body: bill.items.isEmpty
          ? const Center(child: Text('No items on this bill'))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: bill.items.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = bill.items[index];
                return ListTile(
                  title: Text(
                    item.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${item.quantityLabel} × ${formatRupees(item.unitPricePaise)}/${item.unit}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.totalLabel,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        color: const Color(0xFFB91C1C),
                        onPressed: () => bill.removeAt(index),
                      ),
                    ],
                  ),
                );
              },
            ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('TOTAL', style: TextStyle(color: Color(0xFF64748B))),
                    Text(
                      formatRupees(bill.totalPaise),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton(
                onPressed: bill.items.isEmpty || _saving ? null : _markPaid,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF064E3B),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                ),
                child: Text(_saving ? 'Saving...' : 'Mark paid'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
