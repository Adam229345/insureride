import 'package:flutter/material.dart';

import '../models.dart';
import '../store.dart';
import 'common.dart';
import 'quotes.dart';

class VehiclesScreen extends StatelessWidget {
  const VehiclesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My vehicles')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openPage(context, const VehicleForm()),
        icon: const Icon(Icons.add),
        label: const Text('Add vehicle'),
      ),
      body: store.vehicles.isEmpty
          ? const EmptyState(Icons.directions_car, 'No vehicles yet.')
          : ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        children: [for (final v in store.vehicles) _card(context, v)],
      ),
    );
  }

  Widget _card(BuildContext context, Vehicle v) {
    final p = store.latestPolicy(v.id);
    // After an early renewal the old policy still covers the vehicle today.
    final covered = store.policies.any((x) =>
    x.vehicleId == v.id && !x.start.isAfter(today()) && x.daysLeft >= 0);
    final status = covered
        ? (p!.daysLeft <= 30 ? 'Expiring soon' : 'Active')
        : p?.status ?? 'Not insured';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(v.title, style: Theme.of(context).textTheme.titleMedium),
            Text(p == null
                ? 'Year ${v.year}'
                : 'Year ${v.year} · cover ends ${formatDate(p.end)}'),
            const SizedBox(height: 8),
            StatusChip(status),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              children: [
                TextButton(
                    onPressed: () =>
                        openPage(context, QuotesScreen(vehicleId: v.id)),
                    child: const Text('Get quotes')),
                TextButton(
                    onPressed: () => openPage(context, VehicleForm(vehicle: v)),
                    child: const Text('Edit')),
                TextButton(
                    onPressed: () async {
                      if (await confirm(context,
                          'Delete ${v.plate} with its policies and claims?')) {
                        await store.deleteVehicle(v.id);
                      }
                    },
                    child: const Text('Delete')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class VehicleForm extends StatefulWidget {
  const VehicleForm({super.key, this.vehicle});

  final Vehicle? vehicle;

  @override
  State<VehicleForm> createState() => _VehicleFormState();
}

class _VehicleFormState extends State<VehicleForm> {
  final _form = GlobalKey<FormState>();
  late final _plate = TextEditingController(text: widget.vehicle?.plate);
  late final _make = TextEditingController(text: widget.vehicle?.make);
  late final _model = TextEditingController(text: widget.vehicle?.model);
  late final _year =
  TextEditingController(text: widget.vehicle?.year.toString());
  late final _value =
  TextEditingController(text: widget.vehicle?.value.toStringAsFixed(0));
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_plate, _make, _model, _year, _value]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    final year = int.tryParse(_year.text.trim());
    if (year == null || year < 1950 || year > DateTime.now().year + 1) {
      showMessage(context, 'Enter a valid year');
      return;
    }
    _saving = true;
    await store.saveVehicle(Vehicle(
      id: widget.vehicle?.id ?? newId(),
      plate: _plate.text.trim().toUpperCase(),
      make: _make.text.trim(),
      model: _model.text.trim(),
      year: year,
      value: double.parse(_value.text.trim()),
    ));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(
              widget.vehicle == null ? 'Register vehicle' : 'Edit vehicle')),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RequiredField(_plate, 'Plate number'),
              RequiredField(_make, 'Make (e.g. Toyota)'),
              RequiredField(_model, 'Model (e.g. Vios)'),
              RequiredField(_year, 'Year of manufacture', number: true),
              RequiredField(_value, 'Estimated market value', number: true),
              FilledButton(onPressed: _submit, child: const Text('Save')),
            ],
          ),
        ),
      ),
    );
  }
}
