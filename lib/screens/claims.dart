import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models.dart';
import '../store.dart';
import '../theme.dart';
import 'common.dart';

class ClaimsScreen extends StatelessWidget {
  const ClaimsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Claims')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (store.vehicles.isEmpty) {
            showMessage(context, 'Register a vehicle first');
          } else {
            openPage(context, const ReportForm());
          }
        },
        icon: const Icon(Icons.add_a_photo),
        label: const Text('Report accident'),
      ),
      body: store.claims.isEmpty
          ? const EmptyState(Icons.car_crash, 'No accident reports yet.')
          : ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        children: [
          for (final c in store.claims)
            Card(
              child: ListTile(
                title: Text(store.vehicle(c.vehicleId).title),
                subtitle:
                Text('${formatDate(c.date)} · ${c.location}'),
                trailing: StatusChip(c.status),
                onTap: () => openPage(context, ClaimDetail(c)),
              ),
            ),
        ],
      ),
    );
  }
}

class ClaimDetail extends StatelessWidget {
  const ClaimDetail(this.claim, {super.key});

  final Claim claim;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Claim status')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(store.vehicle(claim.vehicleId).title,
                style: Theme.of(context).textTheme.titleLarge),
            Text('${formatDate(claim.date)} · ${claim.location}'),
            const SizedBox(height: 8),
            Text(claim.description),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final path in claim.photos)
                  GestureDetector(
                    onTap: () => showDialog(
                        context: context,
                        builder: (_) => Dialog(
                            child:
                            InteractiveViewer(child: Image.file(File(path))))),
                    child: Image.file(File(path),
                        width: 100, height: 100, fit: BoxFit.cover),
                  ),
              ],
            ),
            const Divider(height: 32),
            for (var i = 0; i < claimStages.length; i++)
              ListTile(
                dense: true,
                leading: Icon(
                  i <= claim.stage
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: i <= claim.stage ? brandRed : Colors.grey,
                ),
                title: Text(claimStages[i]),
              ),
            if (claim.rejected) const StatusChip('Rejected'),
            const Divider(height: 32),
            Text('History', style: Theme.of(context).textTheme.titleMedium),
            for (final h in claim.history) Text(h),
            if (!claim.closed) ...[
              const SizedBox(height: 24),
              const Text('Demo controls (stand in for the insurer)'),
              FilledButton(
                  onPressed: () => store.updateClaim(claim),
                  child: const Text('Simulate next update')),
              if (claim.stage == 1)
                OutlinedButton(
                    onPressed: () => store.updateClaim(claim, reject: true),
                    child: const Text('Simulate rejection')),
            ],
          ],
        ),
      ),
    );
  }
}

class ReportForm extends StatefulWidget {
  const ReportForm({super.key});

  @override
  State<ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends State<ReportForm> {
  final _form = GlobalKey<FormState>();
  final _location = TextEditingController();
  final _description = TextEditingController();
  final List<XFile> _photos = [];
  String _vehicleId = store.vehicles.first.id;
  DateTime _date = today();
  bool _saving = false;

  @override
  void dispose() {
    _location.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _addPhoto(ImageSource source) async {
    try {
      final picked =
      await ImagePicker().pickImage(source: source, imageQuality: 70);
      if (picked != null && mounted) setState(() => _photos.add(picked));
    } catch (e) {
      if (mounted) showMessage(context, 'Could not add photo: $e');
    }
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    if (_photos.isEmpty) {
      showMessage(context, 'Add at least one photo');
      return;
    }
    setState(() => _saving = true);
    try {
      final paths = [
        for (final p in _photos) await keepFile(p.path, p.name),
      ];
      await store.addClaim(Claim(
        id: newId(),
        vehicleId: _vehicleId,
        date: _date,
        location: _location.text.trim(),
        description: _description.text.trim(),
        photos: paths,
      ));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showMessage(context, 'Could not submit: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Accident report')),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _vehicleId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Vehicle'),
                items: [
                  for (final v in store.vehicles)
                    DropdownMenuItem(value: v.id, child: Text(v.title)),
                ],
                onChanged: (v) => _vehicleId = v!,
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                icon: const Icon(Icons.event),
                label: Text('Accident date: ${formatDate(_date)}'),
                onPressed: () async {
                  final now = DateTime.now();
                  final d = await showDatePicker(
                    context: context,
                    initialDate: now,
                    firstDate: DateTime(now.year - 2),
                    lastDate: now,
                  );
                  if (d != null) {
                    setState(
                            () => _date = DateTime.utc(d.year, d.month, d.day));
                  }
                },
              ),
              const SizedBox(height: 14),
              RequiredField(_location, 'Location'),
              RequiredField(_description, 'What happened?', lines: 4),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in _photos)
                    GestureDetector(
                      onLongPress: () => setState(() => _photos.remove(p)),
                      child: Image.file(File(p.path),
                          width: 90, height: 90, fit: BoxFit.cover),
                    ),
                ],
              ),
              if (_photos.isNotEmpty) const Text('Long-press a photo to remove'),
              Row(
                children: [
                  TextButton.icon(
                      onPressed: () => _addPhoto(ImageSource.camera),
                      icon: const Icon(Icons.photo_camera),
                      label: const Text('Camera')),
                  TextButton.icon(
                      onPressed: () => _addPhoto(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library),
                      label: const Text('Gallery')),
                ],
              ),
              FilledButton(
                  onPressed: _saving ? null : _submit,
                  child: const Text('Submit report')),
            ],
          ),
        ),
      ),
    );
  }
}
