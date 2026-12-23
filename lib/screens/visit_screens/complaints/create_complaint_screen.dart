import 'package:flutter/material.dart';

import '../../../services/complaint_services.dart';
import '../../../widgets/drop_down.dart';

class CreateComplaintScreen extends StatefulWidget {
  const CreateComplaintScreen({super.key});

  @override
  State<CreateComplaintScreen> createState() => _CreateComplaintScreenState();
}

class _CreateComplaintScreenState extends State<CreateComplaintScreen> {
  static const _required = {
    'customer',
    'company',
    'assigned_employee',
    'complaint_description',
    'location',
  };
  final _service = ComplaintServices();
  final _form = GlobalKey<FormState>();
  final _values = <String, String>{};
  List<Map<String, dynamic>> _fieldMetadata = [];
  late Future<List<Map<String, dynamic>>> _fields = _loadFields();
  String? _error;
  bool _saving = false;

  Future<List<Map<String, dynamic>>> _loadFields() async {
    final fields = await _service.creationFields();
    final supported = fields
        .where((field) =>
            ComplaintServices.writableFields.contains(field['fieldname']))
        .toList();
    if (!_required.every(
        (name) => supported.any((field) => field['fieldname'] == name))) {
      throw const FormatException(
          'ERP Complaint metadata is missing a required creation field.');
    }
    return _fieldMetadata = supported;
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final id = await _service
          .create(Map.of(_values)..removeWhere((_, value) => value.isEmpty));
      if (mounted) Navigator.pop(context, id);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
        appBar:
            AppBar(centerTitle: true, title: const Text('Create Complaint')),
        body: FutureBuilder(
          future: _fields,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final fields = snapshot.data;
            if (fields == null) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                        'Unable to load Complaint fields. ${snapshot.error ?? ''}'),
                    TextButton(
                      onPressed: () => setState(() => _fields = _loadFields()),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }
            return Form(
              key: _form,
              child: AbsorbPointer(
                absorbing: _saving,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Card(
                        margin: EdgeInsets.zero,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('Complaint details',
                                  style:
                                      Theme.of(context).textTheme.titleMedium),
                              const SizedBox(height: 12),
                              for (final field in fields) _field(field),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_error != null)
                        Text(_error!,
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error)),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _saving ? null : _submit,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                        ),
                        icon: const Icon(Icons.add_task),
                        label: Text(_saving ? 'Creating…' : 'Create Complaint'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _field(Map<String, dynamic> field) {
    final name = field['fieldname'] as String;
    final type = field['fieldtype']?.toString();
    final options = field['options']?.toString() ?? '';
    final company = _values['company'];
    final required =
        _required.contains(name) || field['reqd']?.toString() == '1';
    final title = switch (name) {
      'contact_person_name' => 'Contact Person Name',
      'contact_person_no' => 'Contact Person Number',
      _ => field['label'] ?? name,
    };
    final label = '$title${required ? ' *' : ''}';
    String? validate(String? value) =>
        required && (value ?? '').trim().isEmpty ? 'Required' : null;
    void update(String? input) {
      final value = input?.trim() ?? '';
      if (type == 'Dynamic Link' || type == 'Select' || type == 'Link') {
        setState(() {
          if (name == 'company' && value != company) {
            _values.remove('assigned_employee');
          }
          if (value != _values[name]) {
            for (final dependent in _fieldMetadata) {
              if (dependent['fieldtype'] == 'Dynamic Link' &&
                  dependent['options'] == name) {
                _values.remove(dependent['fieldname']);
              }
            }
            _values[name] = value;
          }
        });
      } else {
        _values[name] = value;
      }
    }

    if (type == 'Link' || type == 'Dynamic Link') {
      final target = type == 'Dynamic Link' ? _values[options] : options;
      final employee = name == 'assigned_employee';
      return _ComplaintLinkField(
        key: ValueKey((name, target, employee ? company : null)),
        service: _service,
        label: label,
        value: _values[name],
        doctype: target,
        employee: employee,
        company: company,
        validator: validate,
        onChanged: update,
      );
    }
    if (type == 'Select') {
      return CustomDropdownButton2(
        items: options
            .split('\n')
            .map((item) => item.trim())
            .where((item) => item.isNotEmpty)
            .toList(),
        value: _values[name]?.isNotEmpty == true ? _values[name] : null,
        labelText: label,
        hintText: label,
        validator: validate,
        onChanged: update,
      );
    }
    if (type == 'Date') {
      return FormField<String>(
        initialValue: _values[name],
        validator: validate,
        builder: (state) => ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(label),
          subtitle: Text(state.errorText ?? state.value ?? 'Select date'),
          trailing: const Icon(Icons.calendar_today_outlined),
          onTap: () async {
            final now = DateTime.now();
            final date = await showDatePicker(
              context: context,
              initialDate: DateTime.tryParse(state.value ?? '') ?? now,
              firstDate: DateTime(now.year - 10),
              lastDate: DateTime(now.year + 10),
            );
            if (date == null || !state.mounted) return;
            final value = date.toIso8601String().split('T').first;
            state.didChange(value);
            update(value);
          },
        ),
      );
    }
    return TextFormField(
      key: ValueKey(name),
      initialValue: _values[name],
      decoration: InputDecoration(labelText: label),
      minLines: name == 'complaint_description' ? 3 : 1,
      maxLines: const {'Text', 'Small Text', 'Long Text', 'Text Editor'}
              .contains(type)
          ? 5
          : 3,
      keyboardType: name == 'contact_person_no' || type == 'Phone'
          ? TextInputType.phone
          : TextInputType.text,
      validator: validate,
      onChanged: update,
    );
  }
}

class _ComplaintLinkField extends StatefulWidget {
  const _ComplaintLinkField({
    super.key,
    required this.service,
    required this.label,
    required this.value,
    required this.doctype,
    required this.employee,
    required this.company,
    required this.onChanged,
    required this.validator,
  });

  final ComplaintServices service;
  final String label;
  final String? value;
  final String? doctype;
  final bool employee;
  final String? company;
  final ValueChanged<String?> onChanged;
  final FormFieldValidator<String> validator;

  @override
  State<_ComplaintLinkField> createState() => _ComplaintLinkFieldState();
}

class _ComplaintLinkFieldState extends State<_ComplaintLinkField> {
  final _rows = <Map<String, dynamic>>[];
  Future<void>? _pending;
  bool _more = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    // The field key includes the target and assignment company.
    if (widget.doctype == 'Customer' ||
        widget.doctype == 'Company' ||
        (widget.employee && (widget.company ?? '').isNotEmpty)) {
      _loadPage();
    }
  }

  Future<void> _loadPage() => _pending ??= _fetchPage();

  Future<void> _fetchPage() async {
    _error = null;
    try {
      final doctype = widget.doctype!;
      final page = await widget.service.recordsPage(
        doctype,
        start: _rows.length,
        filters: widget.employee
            ? {'company': widget.company!, 'status': 'Active'}
            : {},
        fields: switch (doctype) {
          'Employee' => ['name', 'employee_name', 'department', 'designation'],
          'Customer' => ['name', 'customer_name'],
          _ => ['name'],
        },
      );
      _rows.addAll(page);
      _more = page.length == ComplaintServices.pageSize;
    } catch (error) {
      _error = error;
    } finally {
      _pending = null;
    }
  }

  String _label(Map<String, dynamic> row) {
    final name = row['employee_name'] ?? row['customer_name'];
    return name == null || name == row['name']
        ? row['name'].toString()
        : '$name (${row['name']})';
  }

  Future<void> _pick(FormFieldState<String> field) async {
    var query = '';
    var observing = false;
    final id = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) => StatefulBuilder(builder: (context, refresh) {
        Future<void> load() async {
          if (observing) return;
          observing = true;
          await _loadPage();
          observing = false;
          if (context.mounted) refresh(() {});
        }

        final matches = _rows
            .where((row) =>
                query.isEmpty ||
                row.values.any((v) =>
                    v != null && v.toString().toLowerCase().contains(query)))
            .toList();
        if (_more &&
            _error == null &&
            (_rows.isEmpty || query.isNotEmpty || _pending != null)) {
          load();
        }
        return Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: FractionallySizedBox(
            heightFactor: .8,
            child: Column(children: [
              ListTile(
                title:
                    Text(widget.employee ? 'Assign Complaint' : widget.label),
                trailing: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(sheet)),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  decoration: const InputDecoration(
                      hintText: 'Search', prefixIcon: Icon(Icons.search)),
                  onChanged: (text) =>
                      refresh(() => query = text.trim().toLowerCase()),
                ),
              ),
              if (_pending != null) const LinearProgressIndicator(),
              if (_error != null)
                TextButton(
                    onPressed: () {
                      load();
                      refresh(() {});
                    },
                    child: const Text('Unable to load options. Retry')),
              if (matches.isEmpty && !_more)
                Expanded(
                    child: Center(
                        child: Text(widget.employee && query.isEmpty
                            ? 'No active employees in this company'
                            : 'No matches'))),
              if (matches.isNotEmpty)
                Expanded(
                    child: ListView.builder(
                  key: ValueKey(query),
                  itemCount: matches.length +
                      (_more && _pending == null && _error == null ? 1 : 0),
                  itemBuilder: (_, index) {
                    if (index == matches.length) {
                      return TextButton(
                          onPressed: () {
                            load();
                            refresh(() {});
                          },
                          child: const Text('Load more'));
                    }
                    final row = matches[index];
                    final info = [row['department'], row['designation']]
                        .whereType<String>()
                        .where((s) => s.isNotEmpty)
                        .join(' • ');
                    return ListTile(
                      title: Text(_label(row)),
                      subtitle: info.isEmpty ? null : Text(info),
                      selected: row['name'] == field.value,
                      onTap: () => Navigator.pop(sheet, row['name']),
                    );
                  },
                )),
            ]),
          ),
        );
      }),
    );
    if (!field.mounted || id == null) return;
    field.didChange(id);
    widget.onChanged(id);
  }

  @override
  Widget build(BuildContext context) {
    final needsCompany = widget.employee && (widget.company ?? '').isEmpty;
    return FormField<String>(
      initialValue: widget.value,
      validator: widget.validator,
      builder: (field) {
        final selected =
            _rows.where((row) => row['name'] == field.value).firstOrNull;
        return ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(widget.label),
          subtitle: Text(field.errorText ??
              (selected == null
                  ? field.value ??
                      (needsCompany ? 'Select a company first' : 'Select')
                  : _label(selected))),
          trailing: const Icon(Icons.arrow_drop_down),
          onTap: needsCompany || (widget.doctype ?? '').isEmpty
              ? null
              : () => _pick(field),
        );
      },
    );
  }
}
