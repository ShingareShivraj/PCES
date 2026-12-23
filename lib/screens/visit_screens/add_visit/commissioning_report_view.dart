import 'package:flutter/material.dart';

import '../../../services/complaint_services.dart';

class CommissioningReportView extends StatefulWidget {
  const CommissioningReportView({
    super.key,
    required this.visitId,
    required this.checkout,
  });

  final String visitId;
  final Map<String, dynamic> checkout;

  @override
  State<CommissioningReportView> createState() =>
      _CommissioningReportViewState();
}

class _CommissioningReportViewState extends State<CommissioningReportView> {
  final _form = GlobalKey<FormState>();
  late final _items = (widget.checkout['items'] as List).map((item) {
    final row = Map<String, dynamic>.from(item as Map);
    row['yes'] = _checked(row['yes']) ? 1 : 0;
    row['no'] = _checked(row['no']) ? 1 : 0;
    return row;
  }).toList();

  bool _checked(dynamic value) =>
      value == true || value == 1 || value?.toString().trim() == '1';
  late final _templateCount = _items.length;
  String _serial = '';
  String _endUser = '';
  String? _error;
  bool _submitting = false;

  Future<void> _submit() async {
    if (_submitting || !(_form.currentState?.validate() ?? false)) return;
    if (_items.isEmpty) {
      setState(() => _error = 'The report has no checklist rows.');
      return;
    }

    final invalidIndex = _items.indexWhere(
          (row) => (row['yes'] == 1) == (row['no'] == 1),
    );

    if (invalidIndex != -1) {
      final parameter = _items[invalidIndex]['parameter'];
      setState(() {
        _error = 'Select exactly one answer for row '
            '${invalidIndex + 1}: $parameter.';
      });
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final report = await ComplaintServices().submitReport(
        widget.visitId,
        _items,
        panelSerial: _serial.trim(),
        endUser: _endUser.trim(),
      );
      if (mounted) Navigator.pop(context, report);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final checkout = widget.checkout;
    final templateCount = _templateCount;
    final theme = Theme.of(context);
    final answered = _items.where(
          (row) => (row['yes'] == 1) != (row['no'] == 1),
    ).length;
    return PopScope(
      canPop: !_submitting,
      child: Scaffold(
        backgroundColor: theme.brightness == Brightness.dark
            ? const Color(0xFF101A2C)
            : const Color(0xFFEFF5FF),
        appBar: AppBar(
          centerTitle: true,
          backgroundColor: const Color(0xFF153B80),
          foregroundColor: Colors.white,
          title: const Text('Commissioning Report'),
        ),
        body: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF153B80), Color(0xFF245BD5)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: DefaultTextStyle.merge(
                  style: TextStyle(color: Colors.white),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('VCB / PCVCB',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                          )),
                      const SizedBox(height: 8),
                      Text('Complaint: ${checkout['complaint']}'),
                      Text('Customer: ${checkout['customer_name'] ?? checkout['customer']}'),
                      Text('Date: ${checkout['date']}'),
                      Text('Template: ${checkout['template']}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                enabled: !_submitting,
                decoration: const InputDecoration(
                    labelText: 'Panel serial number (optional)'),
                onChanged: (value) => _serial = value,
              ),
              TextFormField(
                enabled: !_submitting,
                decoration: const InputDecoration(
                    labelText: 'End user (ERP User ID, optional)'),
                onChanged: (value) => _endUser = value,
              ),
              const SizedBox(height: 20),
              Text('Checklist', style: theme.textTheme.titleMedium),
              Text('$answered of ${_items.length} answered'),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  color: const Color(0xFF245BD5),
                  value: _items.isEmpty ? 0 : answered / _items.length,
                ),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < _items.length; i++)
                _row(_items[i], i < templateCount),
              TextButton.icon(
                onPressed: _submitting
                    ? null
                    : () => setState(() {
                  _items.add({
                    'parameter': '',
                    'yes': 0,
                    'no': 0,
                    'remark': ''
                  });
                }),
                icon: const Icon(Icons.add),
                label: const Text('Add parameter'),
              ),
              if (_error != null)
                Text(_error!,
                    style:
                    TextStyle(color: Theme.of(context).colorScheme.error)),
              FilledButton(
                onPressed: _submitting ? null : _submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  backgroundColor: const Color(0xFF245BD5),
                  foregroundColor: Colors.white,
                ),
                child: Text(_submitting ? 'Submitting…' : 'Submit report'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(Map<String, dynamic> item, bool templateRow) {
    final answer = item['yes'].toString() == '1'
        ? true
        : item['no'].toString() == '1'
        ? false
        : null;
    return Card(
      key: ObjectKey(item),
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (templateRow)
              Text(item['parameter'].toString(),
                  style: Theme.of(context).textTheme.titleSmall)
            else
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      enabled: !_submitting,
                      initialValue: item['parameter']?.toString(),
                      decoration: const InputDecoration(labelText: 'Parameter'),
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? 'Enter a parameter'
                          : null,
                      onChanged: (value) => item['parameter'] = value.trim(),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Remove parameter',
                    onPressed: _submitting
                        ? null
                        : () => setState(() => _items.remove(item)),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                for (final yes in [true, false])
                  ChoiceChip(
                    label: Text(yes ? 'Yes' : 'No'),
                    avatar: Icon(yes ? Icons.check_circle_outline : Icons.cancel_outlined,
                        size: 18,
                        color: answer == yes
                            ? Colors.white
                            : Theme.of(context).colorScheme.onSurfaceVariant),
                    selected: answer == yes,
                    showCheckmark: false,
                    selectedColor: yes
                        ? const Color(0xFF137044)
                        : const Color(0xFFAD294A),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: answer == yes ? Colors.white : null,
                    ),
                    avatarBorder: const CircleBorder(),
                    onSelected: _submitting
                        ? null
                        : (_) => setState(() {
                      item['yes'] = yes ? 1 : 0;
                      item['no'] = yes ? 0 : 1;
                      _error = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(
              enabled: !_submitting,
              initialValue: item['remark']?.toString(),
              decoration: const InputDecoration(labelText: 'Remark (optional)'),
              onChanged: (value) => item['remark'] = value,
            ),
          ],
        ),
      ),
    );
  }
}
