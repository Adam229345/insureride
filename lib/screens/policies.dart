import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';

import '../models.dart';
import '../store.dart';
import '../theme.dart';
import 'common.dart';

class PoliciesScreen extends StatelessWidget {
  const PoliciesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final list = [...store.policies]..sort((a, b) => a.end.compareTo(b.end));
    return Scaffold(
      appBar: AppBar(title: const Text('Policies')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (store.vehicles.isEmpty) {
            showMessage(context, 'Register a vehicle first');
          } else {
            openPage(context, const PolicyForm());
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Add existing policy'),
      ),
      body: list.isEmpty
          ? const EmptyState(Icons.description, 'No policies yet.')
          : ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        children: [
          for (final p in list)
            Card(
              child: ListTile(
                title: Text(store.vehicle(p.vehicleId).title),
                subtitle:
                Text('${p.insurer}\nExpires ${formatDate(p.end)}'),
                isThreeLine: true,
                trailing: StatusChip(p.status),
                onTap: () => openPage(context, PolicyDetail(p)),
              ),
            ),
        ],
      ),
    );
  }
}

class PolicyDetail extends StatelessWidget {
  const PolicyDetail(this.policy, {super.key});

  final Policy policy;

  Future<void> _attach(BuildContext context) async {
    try {
      final file = await openFile(acceptedTypeGroups: const [
        XTypeGroup(
          label: 'PDF or image',
          extensions: ['pdf', 'jpg', 'jpeg', 'png'],
          mimeTypes: ['application/pdf', 'image/jpeg', 'image/png'],
        ),
      ]);
      if (file == null) return;
      final path = await keepFile(file.path, file.name);
      await store.addDocument(policy, PolicyDocument(file.name, path));
    } catch (e) {
      if (context.mounted) showMessage(context, 'Could not add file: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        // Nothing to show once the policy has been deleted.
        if (!store.policies.contains(policy)) return const Scaffold();
        return Scaffold(
          appBar: AppBar(
            title: const Text('Policy details'),
            actions: [
              IconButton(
                icon: const Icon(Icons.delete),
                onPressed: () async {
                  if (await confirm(context, 'Delete this policy?')) {
                    if (context.mounted) Navigator.pop(context);
                    await store.deletePolicy(policy.id);
                  }
                },
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _attach(context),
            icon: const Icon(Icons.upload_file),
            label: const Text('Add document'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(store.vehicle(policy.vehicleId).title,
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text('Insurer: ${policy.insurer}'),
                      Text('Policy no: ${policy.number}'),
                      Text('Coverage: ${policy.coverage}'),
                      Text('Premium: $currency'
                          '${policy.premium.toStringAsFixed(2)}'),
                      Text('Period: ${formatDate(policy.start)} to '
                          '${formatDate(policy.end)}'),
                      const SizedBox(height: 8),
                      StatusChip(policy.status),
                    ],
                  ),
                ),
              ),
              Text('Documents',
                  style: Theme.of(context).textTheme.titleMedium),
              if (policy.documents.isEmpty)
                const Text('No documents stored yet.'),
              for (final d in policy.documents)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.insert_drive_file,
                        color: brandRed),
                    title: Text(d.name),
                    onTap: () async {
                      final result = await OpenFilex.open(d.path);
                      if (result.type != ResultType.done && context.mounted) {
                        showMessage(context, result.message);
                      }
                    },
                    trailing: IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () async {
                        if (await confirm(context, 'Remove ${d.name}?')) {
                          await store.removeDocument(policy, d);
                        }
                      },
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class PolicyForm extends StatefulWidget {
  const PolicyForm({super.key});

  @override
  State<PolicyForm> createState() => _PolicyFormState();
}

class _PolicyFormState extends State<PolicyForm> {
  final _form = GlobalKey<FormState>();
  final _insurer = TextEditingController();
  final _number = TextEditingController();
  final _coverage = TextEditingController(text: 'Comprehensive');
  final _premium = TextEditingController();
  String _vehicleId = store.vehicles.first.id;
  DateTime? _end;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_insurer, _number, _coverage, _premium]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 3),
    );
    if (d != null) {
      setState(() => _end = DateTime.utc(d.year, d.month, d.day));
    }
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    final end = _end;
    if (end == null) {
      showMessage(context, 'Choose the expiry date');
      return;
    }
    _saving = true;
    await store.addPolicy(Policy(
      id: newId(),
      vehicleId: _vehicleId,
      insurer: _insurer.text.trim(),
      number: _number.text.trim(),
      coverage: _coverage.text.trim(),
      premium: double.parse(_premium.text.trim()),
      start: DateTime.utc(end.year - 1, end.month, end.day + 1),
      end: end,
    ));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add existing policy')),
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
              RequiredField(_insurer, 'Insurer'),
              RequiredField(_number, 'Policy number'),
              RequiredField(_coverage, 'Coverage type'),
              RequiredField(_premium, 'Annual premium', number: true),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.event),
                label: Text(_end == null
                    ? 'Choose expiry date'
                    : 'Expires ${formatDate(_end!)}'),
              ),
              const SizedBox(height: 14),
              FilledButton(onPressed: _submit, child: const Text('Save')),
            ],
          ),
        ),
      ),
    );
  }
}
