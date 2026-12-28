import 'package:flutter/material.dart';

import '../models.dart';
import '../store.dart';
import '../theme.dart';
import 'common.dart';

const _coverages = ['Comprehensive', 'Third party, fire & theft', 'Third party'];

/// Made-up insurers: name, price factor, excess, benefits.
const _insurers = [
  ('SafeDrive (demo)', 1.00, 500, '24h towing, windscreen cover'),
  ('MetroShield (demo)', 0.90, 800, '24h towing'),
  ('Harbour Mutual (demo)', 1.15, 250, 'Towing, courtesy car, windscreen'),
];

/// A simple invented formula. These are not real prices.
double simulatePremium(Vehicle v, String coverage, int ncd, double factor) {
  final rate = switch (coverage) {
    'Comprehensive' => 0.030,
    'Third party, fire & theft' => 0.018,
    _ => 0.010,
  };
  final age = (DateTime.now().year - v.year).clamp(0, 20);
  final base = 150 + v.value * rate;
  return base * (1 + age * 0.015) * factor * (1 - ncd / 100);
}

class QuotesScreen extends StatefulWidget {
  const QuotesScreen({super.key, this.vehicleId});

  final String? vehicleId;

  @override
  State<QuotesScreen> createState() => _QuotesScreenState();
}

class _QuotesScreenState extends State<QuotesScreen> {
  late String? _vehicleId = widget.vehicleId;
  String _coverage = _coverages.first;
  int _ncd = 0;
  bool _buying = false;

  Future<void> _choose(Vehicle v, String insurer, double premium) async {
    if (_buying) return;
    _buying = true;
    // A renewal starts the day after the current cover ends.
    final current = store.latestPolicy(v.id);
    final start = current != null && current.daysLeft >= 0
        ? current.end.add(const Duration(days: 1))
        : today();
    final end = DateTime.utc(start.year + 1, start.month, start.day - 1);
    final ok = await confirm(
        context,
        'Simulate buying $insurer for ${v.plate}?\n'
            '${formatDate(start)} to ${formatDate(end)}\n'
            '$currency${premium.toStringAsFixed(2)}\n\nNo real payment is made.');
    if (ok) {
      final id = newId();
      await store.addPolicy(Policy(
        id: id,
        vehicleId: v.id,
        insurer: insurer,
        number: 'IR-${id.substring(id.length - 8)}',
        coverage: _coverage,
        premium: premium,
        start: start,
        end: end,
      ));
      if (mounted) {
        showMessage(context, 'Policy added');
        Navigator.pop(context);
      }
    }
    _buying = false;
  }

  @override
  Widget build(BuildContext context) {
    if (store.vehicles.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Compare quotes')),
        body: const EmptyState(
            Icons.directions_car, 'Register a vehicle first.'),
      );
    }
    final v = store.vehicle(_vehicleId ??= store.vehicles.first.id);
    final quotes = [
      for (final (name, factor, excess, benefits) in _insurers)
        (name, simulatePremium(v, _coverage, _ncd, factor), excess, benefits),
    ]..sort((a, b) => a.$2.compareTo(b.$2));

    return Scaffold(
      appBar: AppBar(title: const Text('Compare quotes')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<String>(
            initialValue: _vehicleId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Vehicle'),
            items: [
              for (final x in store.vehicles)
                DropdownMenuItem(value: x.id, child: Text(x.title)),
            ],
            onChanged: (x) => setState(() => _vehicleId = x),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _coverage,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Coverage'),
            items: [
              for (final c in _coverages)
                DropdownMenuItem(value: c, child: Text(c)),
            ],
            onChanged: (c) => setState(() => _coverage = c!),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<int>(
            initialValue: _ncd,
            decoration:
            const InputDecoration(labelText: 'No-claim discount (%)'),
            items: [
              for (final n in [0, 10, 20, 30, 40, 50])
                DropdownMenuItem(value: n, child: Text('$n%')),
            ],
            onChanged: (n) => setState(() => _ncd = n!),
          ),
          const SizedBox(height: 16),
          const Text('Simulated quotes, cheapest first'),
          const SizedBox(height: 8),
          for (final (name, premium, excess, benefits) in quotes)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: Theme.of(context).textTheme.titleMedium),
                    Text('$currency${premium.toStringAsFixed(2)} / year',
                        style: const TextStyle(
                            color: brandRed,
                            fontSize: 24,
                            fontWeight: FontWeight.bold)),
                    Text('Excess: $currency$excess'),
                    Text(benefits),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton(
                        onPressed: () => _choose(v, name, premium),
                        child: const Text('Choose'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
