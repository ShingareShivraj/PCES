import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

import '../../../services/complaint_services.dart';
import '../add_visit/add_visit_view.dart';
import 'create_complaint_screen.dart';

class ComplaintListScreen extends StatelessWidget {
  const ComplaintListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<_ComplaintListModel>.reactive(
      viewModelBuilder: _ComplaintListModel.new,
      onViewModelReady: (model) => model.refresh(),
      builder: (context, model, _) => Scaffold(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF101A2C)
            : const Color(0xFFEFF5FF),
        appBar: AppBar(
          centerTitle: true,
          backgroundColor: const Color(0xFF153B80),
          foregroundColor: Colors.white,
          title: Text(model.access == null
              ? 'Complaints'
              : model.canViewAll
              ? 'All Complaints'
              : 'My Complaints'),
        ),
        floatingActionButton: model.canCreate
            ? FloatingActionButton.extended(
          icon: const Icon(Icons.add),
          label: const Text('Create Complaint'),
          onPressed: () async {
            final id = await Navigator.of(context).push<String>(
              MaterialPageRoute(
                  builder: (_) => const CreateComplaintScreen()),
            );
            if (id == null || !context.mounted) return;
            await model.refresh();
            if (context.mounted) await _open(context, model, id);
          },
        )
            : null,
        body: RefreshIndicator(
          onRefresh: model.refresh,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
            itemCount: model.rows.length + 1,
            itemBuilder: (context, index) {
              if (index == model.rows.length) return _footer(model);
              final complaint = model.rows[index];
              final id = complaint['name'] as String;
              final theme = Theme.of(context);
              final colors = theme.colorScheme;
              final status = complaint['status']?.toString() ?? '';
              final customer = complaint['customer_name'] ?? complaint['customer'];
              final date = complaint['scheduled_visit_date']?.toString() ?? '';
              final description =
                  complaint['complaint_description']?.toString().trim() ?? '';
              final contactName =
                  complaint['contact_person_name']?.toString().trim() ?? '';
              final contactNumber =
                  complaint['contact_person_no']?.toString().trim() ?? '';
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 1,
                shadowColor: const Color(0x33245BD5),
                color: colors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: colors.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _open(context, model, id),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: const Color(0xFF245BD5),
                              foregroundColor: Colors.white,
                              child: const Icon(Icons.assignment_outlined),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(customer?.toString() ?? id,
                                      style: theme.textTheme.titleMedium),
                                  if (customer != null)
                                    Text(id, style: theme.textTheme.bodySmall),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                        if (description.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(description, maxLines: 2,
                              overflow: TextOverflow.ellipsis),
                        ],
                        if (contactName.isNotEmpty || contactNumber.isNotEmpty)
                          const SizedBox(height: 12),
                        if (contactName.isNotEmpty)
                          Text('Contact Person Name: $contactName'),
                        if (contactNumber.isNotEmpty)
                          Text('Contact Person Number: $contactNumber'),
                        if (status.isNotEmpty || date.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (status.isNotEmpty)
                                _ComplaintTag(
                                  icon: Icons.circle, label: status,
                                  emphasized: true,
                                ),
                              if (date.isNotEmpty)
                                _ComplaintTag(
                                  icon: Icons.event_outlined, label: date,
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _footer(_ComplaintListModel model) {
    if (model.isBusy) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (model.loadError != null) {
      return ListTile(
        title: const Text('Unable to load complaints'),
        subtitle: Text(model.loadError!),
        trailing: TextButton(onPressed: model.load, child: const Text('Retry')),
      );
    }
    if (model.rows.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 64),
        child: Column(
          children: [
            Icon(Icons.assignment_outlined, size: 44),
            SizedBox(height: 12),
            Text('No complaints'),
          ],
        ),
      );
    }
    if (!model.hasMore) return const SizedBox.shrink();
    return Center(
      child: TextButton(onPressed: model.load, child: const Text('Load more')),
    );
  }

  Future<void> _open(
      BuildContext context, _ComplaintListModel model, String id) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
          builder: (_) =>
              _ComplaintDetails(id: id, canViewAll: model.canViewAll)),
    );
    if (context.mounted) await model.refresh();
  }
}

class _ComplaintListModel extends BaseViewModel {
  final _service = ComplaintServices();
  final rows = <Map<String, dynamic>>[];
  Map<String, dynamic>? access;
  String? loadError;
  var _start = 0;
  bool hasMore = true;
  bool get canViewAll => access?['can_view_all'] == true;
  bool get canCreate => access?['can_create'] == true;

  Future<void> refresh() async {
    if (isBusy) return;
    rows.clear();
    _start = 0;
    hasMore = true;
    access = null;
    await load();
  }

  Future<void> load() async {
    if (isBusy || !hasMore) return;
    loadError = null;
    setBusy(true);
    try {
      access ??= await _service.access();
      final page = await _service.complaints(_start);
      final ids = rows.map((row) => row['name']).toSet();
      rows.addAll(page.where((row) => ids.add(row['name'])));
      _start += page.length;
      hasMore = page.length == ComplaintServices.pageSize;
    } catch (failure) {
      loadError = failure.toString();
    } finally {
      setBusy(false);
    }
  }
}

class _ComplaintDetails extends StatefulWidget {
  const _ComplaintDetails({required this.id, required this.canViewAll});

  final String id;
  final bool canViewAll;

  @override
  State<_ComplaintDetails> createState() => _ComplaintDetailsState();
}

class _ComplaintDetailsState extends State<_ComplaintDetails> {
  final _service = ComplaintServices();
  late Future<Map<String, dynamic>> _detail = _service.complaint(widget.id);
  Future<bool>? _eligible;
  bool _opening = false;

  Future<bool> _isAssigned(Map<String, dynamic> record) async {
    if (!widget.canViewAll) return true;
    final employee = record['assigned_employee']?.toString();
    final company = record['company']?.toString();
    if (employee == null || company == null) return false;
    final rows = await _service.records('Employee', filters: {
      'name': employee,
      'company': company,
      'user_id': await _service.currentUser(),
    });
    return rows.isNotEmpty;
  }

  void _refresh() {
    setState(() {
      _detail = _service.complaint(widget.id);
      _eligible = null;
    });
  }

  Future<void> _visit(String visitId) async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      await Navigator.of(context).push<void>(MaterialPageRoute(
        builder: (_) =>
            AddVisitScreen(VisitId: visitId, complaintId: widget.id),
      ));
      if (mounted) _refresh();
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF101A2C)
          : const Color(0xFFEFF5FF),
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: const Color(0xFF153B80),
        foregroundColor: Colors.white,
        title: const Text('Complaint Details'),
      ),
      body: FutureBuilder(
        future: _detail,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final record = snapshot.data;
          if (record == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Unable to load Complaint. ${snapshot.error ?? ''}'),
                  TextButton(onPressed: _refresh, child: const Text('Retry')),
                ],
              ),
            );
          }
          String? value(List<String> keys) {
            for (final key in keys) {
              final result = record[key]?.toString().trim();
              if (result != null && result.isNotEmpty) return result;
            }
            return null;
          }

          final activeVisit = value(['active_visit']) ?? '';
          final canVisit = activeVisit.isNotEmpty ||
              ['Assigned', 'In Progress'].contains(record['status']);
          final fields = {
            'Customer': value(['customer_name', 'customer']),
            'Status': value(['status']),
            'Billing Status': value(['billed']),
            'Resolved On': value(['resolution_date']),
            'Description': value(['complaint_description']),
            'Scheduled visit date': value(['scheduled_visit_date']),
            'Product Name': value(['product_name', 'product']),
            'Serial number': value(['serial_no']),
            'Warranty': value(['warranty_type']),
            'Contact Person Name': value([
              'contact_person_name', 'contact_name', 'contact_person', 'contact',
            ]),
            'Contact Person Number': value([
              'contact_person_no', 'phone', 'contact_phone', 'contact_mobile',
            ]),
            'Site Location': value(['location', 'site_address']),
            'Work instructions': value(['work_instructions', 'instructions']),
          };
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(widget.id, style: Theme.of(context).textTheme.headlineSmall),
              for (final field in fields.entries)
                if (field.value != null)
                  Card(
                    elevation: 0,
                    child: ListTile(
                      title: Text(field.key),
                      subtitle: SelectableText(field.value!),
                    ),
                  ),
              if (canVisit)
                FutureBuilder(
                  future: _eligible ??= _isAssigned(record),
                  builder: (context, eligibility) {
                    if (eligibility.hasError) {
                      return TextButton(
                        onPressed: _refresh,
                        child: const Text(
                            'Unable to check Visit eligibility. Retry'),
                      );
                    }
                    if (eligibility.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (eligibility.data != true) {
                      return const SizedBox.shrink();
                    }
                    return FilledButton(
                      onPressed: _opening ? null : () => _visit(activeVisit),
                      child: Text(
                          activeVisit.isEmpty ? 'Start Visit' : 'Resume Visit'),
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}


class _ComplaintTag extends StatelessWidget {
  const _ComplaintTag({
    required this.icon,
    required this.label,
    this.emphasized = false,
  });

  final IconData icon;
  final String label;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (emphasized ? label.trim().toLowerCase() : '') {
      'assigned' || 'open' => (const Color(0xFFDBEAFE), const Color(0xFF1E40AF)),
      'in progress' || 'pending' => (const Color(0xFFFFEDC2), const Color(0xFF854000)),
      'completed' || 'closed' || 'resolved' =>
      (const Color(0xFFD9F7E7), const Color(0xFF116343)),
      'cancelled' || 'canceled' || 'rejected' =>
      (const Color(0xFFFFE1E7), const Color(0xFF9F2146)),
      _ => (const Color(0xFFEDE9FE), const Color(0xFF553396)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: emphasized ? 8 : 14, color: foreground),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: foreground, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
