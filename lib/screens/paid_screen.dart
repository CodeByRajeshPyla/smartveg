import 'package:flutter/material.dart';

import '../utils/money.dart';

// Shown after a bill is paid and saved.
class PaidScreen extends StatelessWidget {
  const PaidScreen({super.key, required this.totalPaise, required this.itemCount});

  final int totalPaise;
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle, size: 96, color: Color(0xFF059669)),
                const SizedBox(height: 16),
                const Text(
                  'Paid',
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  formatRupees(totalPaise),
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF064E3B),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$itemCount item(s) · saved',
                  style: const TextStyle(color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0F766E),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Next customer', style: TextStyle(fontSize: 18)),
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
