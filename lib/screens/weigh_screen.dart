import 'package:flutter/material.dart';

import '../models/product.dart';
import 'cart_screen.dart';
import '../services/bill_store.dart';
import '../services/scale_service.dart';
import '../utils/money.dart';
import '../widgets/weight_bar.dart';

class WeighScreen extends StatefulWidget {
  const WeighScreen({super.key});

  @override
  State<WeighScreen> createState() => _WeighScreenState();
}

class _WeighScreenState extends State<WeighScreen> {
  String _filter = 'top';

  static const Map<String, String> _chips = {
    'top': 'Top (80%)',
    'regular': 'Regular',
    'piece': 'Piece / Bunch',
    'slow': 'Slow',
    'all': 'All',
  };

  List<Product> get _visibleProducts {
    return products.where((p) {
      if (_filter == 'all') return true;
      if (_filter == 'piece') return !p.isWeighed;
      return p.category == _filter;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    scale.addListener(_onScaleChanged);
    bill.addListener(_onScaleChanged);
    scale.connect();
  }

  @override
  void dispose() {
    scale.removeListener(_onScaleChanged);
    bill.removeListener(_onScaleChanged);
    super.dispose();
  }

  // The scale or the bill says "something changed" -> redraw this screen.
  void _onScaleChanged() {
    setState(() {});
  }

  // Safety rule: a weighed item needs a stable weight above 10 g.
  // Piece / bunch items are counted, not weighed, so they are always allowed.
  bool _canAdd(Product p) {
    if (!p.isWeighed) return true;
    return scale.isStable && scale.grams >= 10;
  }

  void _addToBill(Product p) {
    if (p.isWeighed) {
      final grams = scale.grams; // capture the weight at the moment of the tap
      bill.addWeighed(p, grams);
      scale.tare(); // zero the scale for the next vegetable
    } else {
      bill.addPiece(p);
    }
    final added = bill.items.lastWhere((item) => item.name == p.name);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Added ${added.name} ${added.quantityLabel} — ${added.totalLabel}',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bill'),
        centerTitle: true,
        backgroundColor: const Color(0xFF0F766E),
        foregroundColor: Colors.white,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Icon(
              Icons.circle,
              size: 12,
              color: scale.isConnected
                  ? const Color(0xFF10B981)
                  : Colors.white38,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: WeightBar(
              grams: scale.grams,
              isStable: scale.isStable,
              onTare: () {
                scale.tare();
              },
            ),
          ),
          if (scale.error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      scale.error!,
                      style: const TextStyle(color: Color(0xFFB91C1C)),
                    ),
                  ),
                  TextButton(
                    onPressed: scale.connect,
                    child: const Text('Retry'),
                  ),
                  TextButton(
                    onPressed: scale.startDemo,
                    child: const Text('Demo scale'),
                  ),
                ],
              ),
            ),
          if (scale.isDemo)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Text('Demo weight'),
                  Expanded(
                    child: Slider(
                      value: scale.grams.clamp(0, 2000),
                      min: 0,
                      max: 2000,
                      divisions: 400,
                      label: '${scale.grams.round()} g',
                      onChanged: (v) => scale.setDemoWeight(v),
                    ),
                  ),
                  TextButton(
                    onPressed: scale.stopDemo,
                    child: const Text('Exit demo'),
                  ),
                ],
              ),
            ),
          if (!scale.isStable)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                border: Border.all(color: const Color(0xFFD97706)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.lock_outline, color: Color(0xFFD97706)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text('Wait for STABLE before selecting a vegetable'),
                  ),
                ],
              ),
            ),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(
              children: [
                for (final chip in _chips.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(chip.value),
                      selected: _filter == chip.key,
                      onSelected: (_) {
                        setState(() {
                          _filter = chip.key;
                        });
                      },
                      showCheckmark: false,
                      selectedColor: const Color(0xFF0F766E),
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _filter == chip.key
                            ? Colors.white
                            : const Color(0xFF0F172A),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.95,
              ),
              itemCount: _visibleProducts.length,
              itemBuilder: (context, index) {
                final p = _visibleProducts[index];
                return GestureDetector(
                  onTap: _canAdd(p) ? () => _addToBill(p) : null,
                  child: Opacity(
                    opacity: _canAdd(p) ? 1.0 : 0.35,
                    child: _tile(p),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: _billBar(),
    );
  }

  // Running total of the current bill, always visible at the bottom.
  Widget _billBar() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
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
                  Text(
                    '${bill.items.length} item(s)',
                    style: const TextStyle(color: Color(0xFF64748B)),
                  ),
                  Text(
                    formatRupees(bill.totalPaise),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
            ),
            FilledButton(
              onPressed: bill.items.isEmpty
                  ? null
                  : () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const CartScreen()),
                      ),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF064E3B),
              ),
              child: const Text('Pay / Bill →'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(Product p) {
    return Container(
      decoration: BoxDecoration(
        color: p.color.withValues(alpha: 0.08),
        border: Border.all(
          color: p.color.withValues(alpha: p.isWeighed ? 0.25 : 0.7),
          width: p.isWeighed ? 1 : 2,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(radius: 18, backgroundColor: p.color),
          const SizedBox(height: 8),
          Text(
            p.name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            p.priceLabel,
            style: TextStyle(fontFamily: 'monospace', color: p.color),
          ),
        ],
      ),
    );
  }
}
