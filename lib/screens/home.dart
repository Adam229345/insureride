import 'package:flutter/material.dart';

import '../models.dart';
import '../store.dart';
import '../theme.dart';
import 'common.dart';
import 'policies.dart';
import 'quotes.dart';
import 'vehicles.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onOpenTab});

  final void Function(int) onOpenTab;

  @override
  Widget build(BuildContext context) {
    final due = <Policy>[
      for (final v in store.vehicles)
        if (store.latestPolicy(v.id) case final p? when p.daysLeft <= 30) p,
    ]..sort((a, b) => a.end.compareTo(b.end));
    final openClaims = store.claims.where((c) => !c.closed).length;

    return Scaffold(
      appBar: AppBar(title: const Text('InsureRide')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: brandRed,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              '${store.vehicles.length} vehicle(s) registered\n'
                  '${due.length} renewal(s) need attention\n'
                  '$openClaims open claim(s)',
              style: const TextStyle(
                  color: Colors.white, fontSize: 18, height: 1.6),
            ),
          ),
          const SizedBox(height: 16),
          if (due.isNotEmpty) ...[
            Text('Renewal reminders',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final p in due)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.notifications_active,
                      color: brandRed),
                  title: Text(store.vehicle(p.vehicleId).title),
                  subtitle: Text(p.daysLeft < 0
                      ? 'Expired on ${formatDate(p.end)}'
                      : 'Expires in ${p.daysLeft} day(s), ${formatDate(p.end)}'),
                  onTap: () => openPage(context, PolicyDetail(p)),
                ),
              ),
          ],
          _action(context, Icons.add_circle, 'Register a vehicle',
                  () => openPage(context, const VehicleForm())),
          _action(context, Icons.compare_arrows, 'Compare insurance quotes',
                  () => openPage(context, const QuotesScreen())),
          _action(context, Icons.folder, 'My policy documents',
                  () => onOpenTab(2)),
          _action(context, Icons.car_crash, 'Report an accident or track claims',
                  () => onOpenTab(3)),
        ],
      ),
    );
  }

  Widget _action(
      BuildContext context, IconData icon, String text, VoidCallback onTap) =>
      Card(
        child: ListTile(
          leading: Icon(icon, color: brandRed),
          title: Text(text),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      );
}
