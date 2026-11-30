import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:geolocation/screens/lead_screen/update_screen/update_viewmodel.dart';
import 'package:geolocation/widgets/full_screen_loader.dart';
import 'package:iconsax/iconsax.dart';
import 'package:stacked/stacked.dart';

import '../../../router.router.dart';

class UpdateLeadScreen extends StatefulWidget {
  final String updateId;

  const UpdateLeadScreen({
    super.key,
    required this.updateId,
  });

  @override
  State<UpdateLeadScreen> createState() => _UpdateLeadScreenState();
}

class _UpdateLeadScreenState extends State<UpdateLeadScreen> {
  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<UpdateLeadModel>.reactive(
      viewModelBuilder: UpdateLeadModel.new,
      onViewModelReady: (model) => model.initialise(context, widget.updateId),
      builder: (context, model, child) {
        return Scaffold(
          backgroundColor: const Color(0xFFF7F8FA),
          appBar: AppBar(
            elevation: 0,
            title: Text(
              model.hasLead ? model.leadData.name! : 'Lead Details',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            actions: [
              if (model.canEditLead)
                IconButton(
                  tooltip: 'Edit Lead',
                  onPressed: model.isActionInProgress
                      ? null
                      : () => _openEditScreen(context, model),
                  icon: const Icon(Icons.edit_outlined),
                ),
            ],
          ),
          body: fullScreenLoader(
            loader: model.isBusy,
            context: context,
            child: _buildBody(context, model),
          ),
          bottomNavigationBar: model.hasLead && model.canEditLead
              ? _CommentComposer(
            controller: model.noteController,
            loading: model.isActionInProgress,
            onSend: () => model.addNote(
              widget.updateId,
              model.noteController.text,
            ),
          )
              : null,
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, UpdateLeadModel model) {
    if (model.loadError != null && !model.hasLead) {
      return _ErrorState(
        message: model.loadError!,
        onRetry: () => model.refresh(context, widget.updateId),
      );
    }

    if (!model.hasLead) return const SizedBox.shrink();

    return RefreshIndicator(
      onRefresh: () => model.refresh(context, widget.updateId),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          14,
          14,
          14,
          model.canEditLead ? 18 : 28,
        ),
        children: [
          if (model.isAssignedReadOnly) ...[
            const _ReadOnlyBanner(),
            const SizedBox(height: 10),
          ],
          _LeadHeaderCard(
            model: model,
            onImageTap: () => _showFullLeadImage(
              context,
              model.leadData.image,
            ),
          ),
          const SizedBox(height: 10),
          _ContactActions(model: model),
          const SizedBox(height: 12),
          _InfoSection(
            title: 'Personal Information',
            icon: Icons.person_outline_rounded,
            rows: [
              _InfoValue('Lead Owner', model.leadData.leadOwner),
              _InfoValue('Name', model.leadData.leadName),
              _InfoValue('Type', model.leadData.marketSegment),
              _InfoValue('Territory', model.leadData.territory),
            ],
          ),
          _InfoSection(
            title: 'Contact Details',
            icon: Icons.contact_phone_outlined,
            rows: [
              _InfoValue('Email', model.leadData.emailId, accent: true),
              _InfoValue('Mobile', model.leadData.mobileNo),
              _InfoValue('WhatsApp', model.leadData.whatsappNo),
            ],
          ),
          _InfoSection(
            title: 'Company Information',
            icon: Icons.business_outlined,
            rows: [
              _InfoValue('Organisation', model.leadData.companyName),
              _InfoValue('Category', model.leadData.industry),
              _InfoValue('GSTIN', model.leadData.gstIn),
            ],
          ),
          _InfoSection(
            title: 'Address Details',
            icon: Icons.location_on_outlined,
            rows: [
              _InfoValue('Address', model.leadData.address),
              _InfoValue('City', model.leadData.city),
              _InfoValue('State', model.leadData.state),
              _InfoValue('Pincode', model.leadData.pincode?.toString()),
            ],
          ),
          if ((model.leadData.source ?? '').trim().isNotEmpty)
            _InfoSection(
              title: 'Source Information',
              icon: Icons.campaign_outlined,
              rows: [
                _InfoValue('Source', model.leadData.source),
                if ((model.leadData.source ?? '').toLowerCase() ==
                    'existing customer')
                  _InfoValue('Customer', model.leadData.customer, accent: true),
              ],
            ),
          if ((model.leadData.description ?? '').trim().isNotEmpty)
            _DescriptionCard(description: model.leadData.description!),
          const SizedBox(height: 2),
          _CommentsSection(
            model: model,
            leadId: widget.updateId,
          ),
        ],
      ),
    );
  }

  Future<void> _openEditScreen(
      BuildContext context,
      UpdateLeadModel model,
      ) async {
    if (!model.canEditLead) return;

    final result = await Navigator.pushNamed(
      context,
      Routes.addLeadScreen,
      arguments: AddLeadScreenArguments(leadId: widget.updateId),
    );

    if (result == true && context.mounted) {
      await model.refresh(context, widget.updateId);
    }
  }

  void _showFullLeadImage(BuildContext context, String? imageUrl) {
    if ((imageUrl ?? '').trim().isEmpty) return;

    showDialog<void>(
      context: context,
      barrierColor: Colors.black,
      builder: (dialogContext) {
        return Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: Stack(
              children: [
                Center(
                  child: Hero(
                    tag: 'lead-image-${widget.updateId}',
                    child: InteractiveViewer(
                      minScale: .8,
                      maxScale: 4,
                      child: CachedNetworkImage(
                        imageUrl: imageUrl!,
                        fit: BoxFit.contain,
                        errorWidget: (_, __, ___) => Image.asset(
                          'assets/images/profile.png',
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 6,
                  right: 8,
                  child: IconButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ReadOnlyBanner extends StatelessWidget {
  const _ReadOnlyBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _C.assignedTint,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _C.assignedBorder),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.assignment_ind_outlined, color: _C.assigned, size: 20),
          SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Assigned to you',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _C.assigned,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'You can view this Lead and contact the customer. Only the creator can edit it.',
                  style: TextStyle(fontSize: 11.5, color: _C.textBody),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LeadHeaderCard extends StatelessWidget {
  final UpdateLeadModel model;
  final VoidCallback onImageTap;

  const _LeadHeaderCard({
    required this.model,
    required this.onImageTap,
  });

  @override
  Widget build(BuildContext context) {
    final lead = model.leadData;
    final statusColor = model.getStatusColor(lead.status);
    final imageUrl = (lead.image ?? '').trim();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: model.isAssignedReadOnly ? _C.assignedBorder : _C.border,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 9,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: imageUrl.isEmpty ? null : onImageTap,
            child: Hero(
              tag: 'lead-image-${lead.name}',
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(15),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 124,
                  child: CachedNetworkImage(
                    imageUrl: imageUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    errorWidget: (_, __, ___) => Image.asset(
                      'assets/images/profile.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 12, 13, 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _value(lead.leadName, fallback: 'Unknown Lead'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: _C.textHead,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _value(lead.companyName, fallback: lead.name ?? ''),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: _C.textSubtle,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (model.canEditLead)
                      _StatusDropdown(
                        value: UpdateLeadModel.statusOptions.contains(lead.status)
                            ? lead.status
                            : null,
                        busy: model.isActionInProgress,
                        color: statusColor,
                        onChanged: (status) async {
                          if (status == null || status == lead.status) return;
                          final confirmed = await model.confirmStatusChange(
                            context,
                            status,
                          );
                          if (confirmed) {
                            await model.changeStatus(lead.name ?? '', status);
                          }
                        },
                      )
                    else
                      _StatusBadge(
                        status: lead.status ?? 'Unknown',
                        color: statusColor,
                      ),
                  ],
                ),
                const SizedBox(height: 9),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: _C.textSubtle,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _value(
                          lead.locationAddress,
                          fallback: 'Address not available',
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.3,
                          color: _C.textBody,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactActions extends StatelessWidget {
  final UpdateLeadModel model;

  const _ContactActions({required this.model});

  @override
  Widget build(BuildContext context) {
    final mobile = model.leadData.mobileNo ?? '';
    final email = model.leadData.emailId ?? '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _ActionButton(
            icon: Iconsax.call,
            label: 'Phone',
            enabled: mobile.trim().isNotEmpty,
            onTap: () => model.callService.call(mobile),
          ),
          _ActionButton(
            icon: Icons.message_outlined,
            label: 'Message',
            enabled: mobile.trim().isNotEmpty,
            onTap: () => model.callService.sendSms(mobile),
          ),
          _ActionButton(
            icon: Icons.email_outlined,
            label: 'Email',
            enabled: email.trim().isNotEmpty,
            onTap: () => model.callService.sendEmail(email),
          ),
          _ActionButton(
            icon: Iconsax.message5,
            label: 'WhatsApp',
            enabled: mobile.trim().isNotEmpty,
            onTap: () => model.openWhatsApp(mobile),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 39,
              height: 39,
              decoration: BoxDecoration(
                color: enabled ? _C.tint : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                icon,
                color: enabled ? _C.primary : Colors.grey.shade400,
                size: 20,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                color: enabled ? _C.textBody : Colors.grey.shade400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<_InfoValue> rows;

  const _InfoSection({
    required this.title,
    required this.icon,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    final visibleRows = rows.where((row) => row.hasValue).toList();
    if (visibleRows.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(13, 12, 13, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: _C.primary),
              const SizedBox(width: 7),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: _C.textHead,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (var index = 0; index < visibleRows.length; index++) ...[
            _InfoRow(value: visibleRows[index]),
            if (index != visibleRows.length - 1)
              const Divider(height: 1, color: _C.divider),
          ],
        ],
      ),
    );
  }
}

class _InfoValue {
  final String label;
  final String? value;
  final bool accent;

  const _InfoValue(this.label, this.value, {this.accent = false});

  bool get hasValue => (value ?? '').trim().isNotEmpty;
}

class _InfoRow extends StatelessWidget {
  final _InfoValue value;

  const _InfoRow({required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              value.label,
              style: const TextStyle(fontSize: 11.5, color: _C.textSubtle),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value.value!.trim(),
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.3,
                fontWeight: FontWeight.w600,
                color: value.accent ? _C.primary : _C.textBody,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DescriptionCard extends StatelessWidget {
  final String description;

  const _DescriptionCard({required this.description});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.description_outlined, size: 18, color: _C.primary),
              SizedBox(width: 7),
              Text(
                'Description',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: _C.textHead,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            description,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: _C.textBody,
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentsSection extends StatelessWidget {
  final UpdateLeadModel model;
  final String leadId;

  const _CommentsSection({
    required this.model,
    required this.leadId,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Comments',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: _C.textHead,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: _C.tint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${model.notes.length}',
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: _C.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (model.notesError != null)
          _SmallMessage(
            icon: Icons.error_outline_rounded,
            message: model.notesError!,
          )
        else if (model.notes.isEmpty)
          const _SmallMessage(
            icon: Icons.chat_bubble_outline_rounded,
            message: 'No comments added yet.',
          )
        else
          for (final note in model.notes)
            _CommentCard(
              note: note.note ?? '',
              author: note.commented ?? '',
              date: note.addedOn ?? '',
              imageUrl: note.image,
              canDelete: model.canEditLead,
              busy: model.isActionInProgress,
              onDelete: () => _confirmDelete(
                context,
                model,
                leadId,
                note.name ?? 0,
              ),
            ),
      ],
    );
  }

  Future<void> _confirmDelete(
      BuildContext context,
      UpdateLeadModel model,
      String leadId,
      int noteId,
      ) async {
    if (!model.canEditLead || noteId <= 0) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Comment?'),
        content: const Text('This comment will be permanently deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _C.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    ) ??
        false;

    if (confirmed) await model.deleteNote(leadId, noteId);
  }
}

class _CommentCard extends StatelessWidget {
  final String note;
  final String author;
  final String date;
  final String? imageUrl;
  final bool canDelete;
  final bool busy;
  final VoidCallback onDelete;

  const _CommentCard({
    required this.note,
    required this.author,
    required this.date,
    required this.imageUrl,
    required this.canDelete,
    required this.busy,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _C.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipOval(
            child: CachedNetworkImage(
              imageUrl: imageUrl ?? '',
              width: 36,
              height: 36,
              fit: BoxFit.cover,
              errorWidget: (_, __, ___) => Image.asset(
                'assets/images/profile.png',
                width: 36,
                height: 36,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  note,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: _C.textBody,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  [author, date].where((value) => value.trim().isNotEmpty).join(' • '),
                  style: const TextStyle(fontSize: 10.5, color: _C.textSubtle),
                ),
              ],
            ),
          ),
          if (canDelete)
            IconButton(
              tooltip: 'Delete comment',
              visualDensity: VisualDensity.compact,
              onPressed: busy ? null : onDelete,
              icon: const Icon(Icons.delete_outline_rounded, size: 19),
              color: _C.red,
            ),
        ],
      ),
    );
  }
}

class _CommentComposer extends StatelessWidget {
  final TextEditingController controller;
  final bool loading;
  final VoidCallback onSend;

  const _CommentComposer({
    required this.controller,
    required this.loading,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: _C.border)),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                enabled: !loading,
                minLines: 1,
                maxLines: 3,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  hintText: 'Add a comment...',
                  hintStyle: const TextStyle(fontSize: 12.5),
                  filled: true,
                  fillColor: const Color(0xFFF1F5F9),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: 'Send comment',
              onPressed: loading ? null : onSend,
              icon: loading
                  ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
                  : const Icon(Icons.send_rounded, size: 19),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusDropdown extends StatelessWidget {
  final String? value;
  final bool busy;
  final Color color;
  final ValueChanged<String?> onChanged;

  const _StatusDropdown({
    required this.value,
    required this.busy,
    required this.color,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 125,
      child: DropdownButtonFormField<String>(
        value: value,
        isExpanded: true,
        isDense: true,
        decoration: InputDecoration(
          filled: true,
          fillColor: color.withOpacity(.12),
          contentPadding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
        icon: const Icon(Icons.expand_more_rounded, size: 18),
        items: UpdateLeadModel.statusOptions.map((status) {
          return DropdownMenuItem<String>(
            value: status,
            child: Text(
              status,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
            ),
          );
        }).toList(),
        onChanged: busy ? null : onChanged,
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  final Color color;

  const _StatusBadge({required this.status, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 120),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _SmallMessage extends StatelessWidget {
  final IconData icon;
  final String message;

  const _SmallMessage({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _C.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 19, color: _C.textSubtle),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 12, color: _C.textSubtle),
            ),
          ),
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
            const SizedBox(height: 10),
            const Text(
              'Unable to load Lead',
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

String _value(String? value, {String fallback = '—'}) {
  final text = value?.trim() ?? '';
  return text.isEmpty ? fallback : text;
}

class _C {
  static const primary = Color(0xFF2563EB);
  static const tint = Color(0xFFEFF6FF);
  static const border = Color(0xFFDBEAFE);
  static const divider = Color(0xFFEFF6FF);
  static const textHead = Color(0xFF1E3A8A);
  static const textBody = Color(0xFF334155);
  static const textSubtle = Color(0xFF64748B);
  static const red = Color(0xFFDC2626);
  static const assigned = Color(0xFF7C3AED);
  static const assignedTint = Color(0xFFF3E8FF);
  static const assignedBorder = Color(0xFFC4B5FD);
}
