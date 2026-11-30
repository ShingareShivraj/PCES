import 'package:flutter/material.dart';
import 'package:geolocation/model/list_lead_model.dart';
import 'package:geolocation/screens/lead_screen/lead_list/lead_viewmodel.dart';
import 'package:geolocation/widgets/full_screen_loader.dart';
import 'package:intl/intl.dart';
import 'package:stacked/stacked.dart';

class LeadListScreen extends StatefulWidget {
  const LeadListScreen({super.key});

  @override
  State<LeadListScreen> createState() => _LeadListScreenState();
}

class _LeadListScreenState extends State<LeadListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
  }

  LeadListViewModel? _model;

  void _handleScroll() {
    if (!_scrollController.hasClients || _model == null) return;
    if (_scrollController.position.extentAfter < 280) {
      _model!.loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<LeadListViewModel>.reactive(
      viewModelBuilder: LeadListViewModel.new,
      onViewModelReady: (model) {
        _model = model;
        model.initialise();
      },
      builder: (context, model, child) {
        _model = model;
        return Scaffold(
          backgroundColor: _C.bg,
          appBar: AppBar(
            title: const Text(
              'Leads',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            centerTitle: true,
            elevation: 0,
          ),
          body: fullScreenLoader(
            context: context,
            loader: model.isBusy,
            child: Column(
              children: [
                _SearchAndFilter(
                  controller: _searchController,
                  model: model,
                  onFilterTap: () => _showTerritoryFilter(context, model),
                ),
                _ViewFilters(model: model),
                if (model.errorMessage != null && model.hasLeads)
                  _InlineError(
                    message: model.errorMessage!,
                    onRetry: model.refresh,
                  ),
                Expanded(child: _buildContent(context, model)),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => model.createLead(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text(
              'Create Lead',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        );
      },
    );
  }

  Widget _buildContent(BuildContext context, LeadListViewModel model) {
    if (model.errorMessage != null && !model.hasLeads) {
      return _ErrorState(
        message: model.errorMessage!,
        onRetry: model.retry,
      );
    }

    if (!model.hasLeads) {
      return RefreshIndicator(
        onRefresh: model.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.sizeOf(context).height * .48,
              child: _EmptyState(
                title: model.emptyTitle,
                message: model.emptyMessage,
                showClear: model.hasActiveFilters || model.searchText.isNotEmpty,
                onClear: () async {
                  _searchController.clear();
                  await model.clearSearch();
                  await model.clearFilters();
                },
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: model.refresh,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(0, 5, 0, 100),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: model.filterleadlist.length +
            (model.isLoadingMore || model.hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= model.filterleadlist.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.2),
                ),
              ),
            );
          }

          final lead = model.filterleadlist[index];
          return LeadCard(
            lead: lead,
            onTap: () => model.onRowClick(context, lead),
          );
        },
      ),
    );
  }

  Future<void> _showTerritoryFilter(
      BuildContext context,
      LeadListViewModel model,
      ) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _TerritorySheet(
          territories: model.territories,
          selectedTerritory: model.selectedTerritory,
        );
      },
    );

    if (selected != null) {
      await model.selectTerritory(selected == '__all__' ? '' : selected);
    }
  }
}

class _SearchAndFilter extends StatelessWidget {
  final TextEditingController controller;
  final LeadListViewModel model;
  final VoidCallback onFilterTap;

  const _SearchAndFilter({
    required this.controller,
    required this.model,
    required this.onFilterTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 7),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: model.filterBySearch,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search lead or company...',
                hintStyle: const TextStyle(fontSize: 13),
                prefixIcon: const Icon(Icons.search_rounded, size: 21),
                suffixIcon: controller.text.isEmpty
                    ? null
                    : IconButton(
                  tooltip: 'Clear search',
                  onPressed: () {
                    controller.clear();
                    model.clearSearch();
                  },
                  icon: const Icon(Icons.close_rounded, size: 19),
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _C.border),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Stack(
            clipBehavior: Clip.none,
            children: [
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
                child: InkWell(
                  onTap: onFilterTap,
                  borderRadius: BorderRadius.circular(13),
                  child: Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: model.selectedTerritory.isNotEmpty
                            ? _C.primary
                            : _C.border,
                      ),
                    ),
                    child: Icon(
                      Icons.tune_rounded,
                      color: model.selectedTerritory.isNotEmpty
                          ? _C.primary
                          : _C.textSubtle,
                    ),
                  ),
                ),
              ),
              if (model.selectedTerritory.isNotEmpty)
                const Positioned(
                  top: -2,
                  right: -2,
                  child: CircleAvatar(
                    radius: 5,
                    backgroundColor: _C.primary,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ViewFilters extends StatelessWidget {
  final LeadListViewModel model;

  const _ViewFilters({required this.model});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 43,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 2, 12, 7),
        children: [
          _FilterChip(
            label: 'All',
            count: model.createdCount + model.assignedCount,
            selected: model.selectedView == 'all',
            onTap: () => model.selectView('all'),
          ),
          const SizedBox(width: 7),
          _FilterChip(
            label: 'Created by me',
            count: model.createdCount,
            selected: model.selectedView == 'created',
            onTap: () => model.selectView('created'),
          ),
          const SizedBox(width: 7),
          _FilterChip(
            label: 'Assigned to me',
            count: model.assignedCount,
            selected: model.selectedView == 'assigned',
            onTap: () => model.selectView('assigned'),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? _C.primary : Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? _C.primary : _C.border),
          ),
          child: Text(
            '$label ($count)',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : _C.textBody,
            ),
          ),
        ),
      ),
    );
  }
}

class LeadCard extends StatelessWidget {
  final ListLeadModel lead;
  final VoidCallback onTap;

  const LeadCard({
    super.key,
    required this.lead,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final assigned = lead.isOnlyAssignedToMe;
    final title = (lead.companyName ?? '').trim().isNotEmpty
        ? lead.companyName!.trim()
        : lead.displayName;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: assigned ? _C.assignedSurface : Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: assigned ? _C.assignedBorder : _C.border,
          width: assigned ? 1.3 : 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(15),
          child: Stack(
            children: [
              if (assigned)
                Positioned(
                  left: 0,
                  top: 12,
                  bottom: 12,
                  child: Container(
                    width: 3.5,
                    decoration: BoxDecoration(
                      color: _C.assigned,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _LeadAvatar(title: title, assigned: assigned),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: _C.textHead,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${lead.name}${(lead.leadName ?? '').trim().isEmpty ? '' : ' • ${lead.leadName}'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: _C.textSubtle,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 7),
                        StatusBadge(status: lead.status ?? ''),
                      ],
                    ),
                    if (assigned) ...[
                      const SizedBox(height: 9),
                      const _AssignedBadge(),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 14,
                      runSpacing: 7,
                      children: [
                        _MetaItem(
                          icon: Icons.public_outlined,
                          text: lead.territory ?? 'Territory not set',
                        ),
                        if ((lead.mobileNo ?? '').trim().isNotEmpty)
                          _MetaItem(
                            icon: Icons.phone_outlined,
                            text: lead.mobileNo!,
                          ),
                      ],
                    ),
                    if ((lead.customLocationAddress ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 7),
                      _MetaItem(
                        icon: Icons.location_on_outlined,
                        text: lead.customLocationAddress!,
                        maxLines: 2,
                      ),
                    ],
                    const SizedBox(height: 9),
                    const Divider(height: 1, color: _C.divider),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          size: 13,
                          color: _C.textSubtle,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _formatDate(lead.creation),
                          style: const TextStyle(
                            fontSize: 11,
                            color: _C.textSubtle,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 19,
                          color: assigned ? _C.assigned : _C.textSubtle,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _formatDate(String? value) {
    if (value == null || value.trim().isEmpty) return 'Date not available';
    try {
      return DateFormat('dd MMM yyyy • hh:mm a').format(DateTime.parse(value));
    } catch (_) {
      return value;
    }
  }
}

class _LeadAvatar extends StatelessWidget {
  final String title;
  final bool assigned;

  const _LeadAvatar({required this.title, required this.assigned});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: assigned ? _C.assignedTint : _C.tint,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: assigned ? _C.assignedBorder : _C.borderLight,
        ),
      ),
      child: Text(
        title.trim().isEmpty ? '?' : title.trim()[0].toUpperCase(),
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: assigned ? _C.assigned : _C.primary,
        ),
      ),
    );
  }
}

class _AssignedBadge extends StatelessWidget {
  const _AssignedBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: _C.assignedTint,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _C.assignedBorder),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.assignment_ind_outlined, size: 14, color: _C.assigned),
          SizedBox(width: 5),
          Text(
            'Assigned to you',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: _C.assigned,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  final IconData icon;
  final String text;
  final int maxLines;

  const _MetaItem({
    required this.icon,
    required this.text,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 12,
        height: 1.25,
        color: _C.textBody,
        fontWeight: FontWeight.w500,
      ),
    );

    return Row(
      mainAxisSize: maxLines == 1 ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(width: 1),
        Icon(icon, size: 14, color: _C.textSubtle),
        const SizedBox(width: 6),
        if (maxLines == 1) label else Expanded(child: label),
      ],
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final style = _statusStyle(status);
    return Container(
      constraints: const BoxConstraints(maxWidth: 92),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: style.border),
      ),
      child: Text(
        status.isEmpty ? 'Unknown' : status,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: style.foreground,
        ),
      ),
    );
  }

  _StatusStyle _statusStyle(String value) {
    switch (value.toLowerCase()) {
      case 'converted':
        return const _StatusStyle(_C.green, _C.greenBg, _C.greenBorder);
      case 'interested':
        return const _StatusStyle(_C.amber, _C.amberBg, _C.amberBorder);
      case 'opportunity':
        return const _StatusStyle(_C.indigo, _C.indigoBg, _C.indigoBorder);
      case 'lost quotation':
        return const _StatusStyle(_C.red, _C.redBg, _C.redBorder);
      case 'lead':
        return const _StatusStyle(_C.primary, _C.tint, _C.borderLight);
      default:
        return const _StatusStyle(
          Color(0xFF64748B),
          Color(0xFFF1F5F9),
          Color(0xFFCBD5E1),
        );
    }
  }
}

class _TerritorySheet extends StatefulWidget {
  final List<String> territories;
  final String selectedTerritory;

  const _TerritorySheet({
    required this.territories,
    required this.selectedTerritory,
  });

  @override
  State<_TerritorySheet> createState() => _TerritorySheetState();
}

class _TerritorySheetState extends State<_TerritorySheet> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final items = widget.territories.where((territory) {
      return query.isEmpty || territory.toLowerCase().contains(query);
    }).toList();

    return DraggableScrollableSheet(
      initialChildSize: .70,
      minChildSize: .42,
      maxChildSize: .92,
      expand: false,
      builder: (context, controller) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: _C.border,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Filter by Territory',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  onChanged: (value) => setState(() => query = value.toLowerCase()),
                  decoration: InputDecoration(
                    hintText: 'Search territory',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: _C.bg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: controller,
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 18),
                  itemCount: items.length + 1,
                  itemBuilder: (context, index) {
                    final territory = index == 0 ? '' : items[index - 1];
                    final selected = territory == widget.selectedTerritory;
                    return ListTile(
                      dense: true,
                      leading: Icon(
                        index == 0 ? Icons.public_rounded : Icons.location_on_outlined,
                        size: 20,
                        color: selected ? _C.primary : _C.textSubtle,
                      ),
                      title: Text(index == 0 ? 'All territories' : territory),
                      trailing: selected
                          ? const Icon(Icons.check_circle_rounded, color: _C.primary)
                          : null,
                      onTap: () => Navigator.pop(
                        context,
                        index == 0 ? '__all__' : territory,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _InlineError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _InlineError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 1, 12, 5),
      padding: const EdgeInsets.fromLTRB(10, 7, 5, 7),
      decoration: BoxDecoration(
        color: _C.redBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _C.redBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, size: 18, color: _C.red),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, color: _C.red),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 42, color: _C.textSubtle),
            const SizedBox(height: 12),
            const Text(
              'Unable to load Leads',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 5),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: _C.textSubtle),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String title;
  final String message;
  final bool showClear;
  final VoidCallback onClear;

  const _EmptyState({
    required this.title,
    required this.message,
    required this.showClear,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _C.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.inbox_outlined, size: 38, color: _C.borderLight),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: _C.textHead,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: _C.textSubtle),
            ),
            if (showClear) ...[
              const SizedBox(height: 10),
              TextButton(onPressed: onClear, child: const Text('Clear filters')),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusStyle {
  final Color foreground;
  final Color background;
  final Color border;

  const _StatusStyle(this.foreground, this.background, this.border);
}

class _C {
  static const primary = Color(0xFF2563EB);
  static const bg = Color(0xFFF0F4FF);
  static const border = Color(0xFFDBEAFE);
  static const borderLight = Color(0xFFBFDBFE);
  static const divider = Color(0xFFEFF6FF);
  static const tint = Color(0xFFEFF6FF);
  static const textHead = Color(0xFF1E3A8A);
  static const textBody = Color(0xFF334155);
  static const textSubtle = Color(0xFF64748B);

  static const assigned = Color(0xFF7C3AED);
  static const assignedTint = Color(0xFFF3E8FF);
  static const assignedSurface = Color(0xFFFCFAFF);
  static const assignedBorder = Color(0xFFC4B5FD);

  static const green = Color(0xFF059669);
  static const greenBg = Color(0xFFD1FAE5);
  static const greenBorder = Color(0xFF86EFAC);
  static const red = Color(0xFFDC2626);
  static const redBg = Color(0xFFFEE2E2);
  static const redBorder = Color(0xFFFCA5A5);
  static const amber = Color(0xFFD97706);
  static const amberBg = Color(0xFFFEF3C7);
  static const amberBorder = Color(0xFFFCD34D);
  static const indigo = Color(0xFF4F46E5);
  static const indigoBg = Color(0xFFEEF2FF);
  static const indigoBorder = Color(0xFFC7D2FE);
}
