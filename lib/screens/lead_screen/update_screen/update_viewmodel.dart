import 'dart:io';

import 'package:flutter/material.dart';
import 'package:geolocation/model/add_lead_model.dart';
import 'package:geolocation/model/notes_list.dart';
import 'package:geolocation/services/update_lead_services.dart';
import 'package:logger/logger.dart';
import 'package:stacked/stacked.dart';
import 'package:stacked_services/stacked_services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../services/add_lead_services.dart';
import '../../../services/call_services.dart';

class UpdateLeadModel extends BaseViewModel {
  final CallsAndMessagesService callService = CallsAndMessagesService();
  final AddLeadServices _leadService = AddLeadServices();
  final UpdateLeadServices _updateService = UpdateLeadServices();
  final Logger _logger = Logger();

  final TextEditingController noteController = TextEditingController();

  AddLeadModel leadData = AddLeadModel();
  List<NotesList> notes = [];

  String? loadError;
  String? notesError;
  bool isActionInProgress = false;

  bool get hasLead => (leadData.name ?? '').trim().isNotEmpty;
  bool get canEditLead => leadData.canEdit == true;

  bool get isAssignedReadOnly {
    return leadData.isAssignedToMe == true && !canEditLead;
  }

  String get accessLabel {
    if (isAssignedReadOnly) return 'Assigned to you • View only';
    if (leadData.isCreatedByMe == true) return 'Created by you';
    return 'Lead details';
  }

  static const List<String> statusOptions = [
    'Lead',
    'Open',
    'Replied',
    'Opportunity',
    'Quotation',
    'Lost Quotation',
    'Interested',
    'Converted',
    'Do Not Contact',
  ];

  Color getStatusColor(String? status) {
    switch (status) {
      case 'Open':
        return Colors.blue;
      case 'Replied':
        return Colors.indigo;
      case 'Opportunity':
      case 'Quotation':
        return Colors.orange;
      case 'Interested':
        return Colors.amber.shade800;
      case 'Converted':
        return Colors.green;
      case 'Lost Quotation':
      case 'Do Not Contact':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Future<void> initialise(BuildContext context, String leadId) async {
    if (leadId.trim().isEmpty) {
      loadError = 'Lead ID is required.';
      notifyListeners();
      return;
    }

    setBusy(true);
    loadError = null;
    notesError = null;

    try {
      final lead = await _leadService.getLead(leadId);
      if (lead == null) {
        loadError = 'Unable to load Lead details.';
        return;
      }

      leadData = lead;
      await _loadNotes(leadId);
      _logger.i('Lead loaded: ${leadData.name}');
    } catch (error, stackTrace) {
      loadError = _readableError(error);
      _logger.e(
        'Error initializing Lead',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      setBusy(false);
    }
  }

  Future<void> _loadNotes(String leadId) async {
    try {
      final dynamic loadedNotes = await _updateService.getnotes(leadId);
      notes = loadedNotes is List<NotesList> ? loadedNotes : <NotesList>[];
    } catch (error, stackTrace) {
      notes = [];
      notesError = 'Comments could not be loaded.';
      _logger.e(
        'Error loading Lead comments',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> refresh(BuildContext context, String leadId) async {
    if (isBusy) return;
    await initialise(context, leadId);
  }

  Future<void> openWhatsApp(String contact) async {
    final number = contact.replaceAll(RegExp(r'[^0-9+]'), '');
    if (number.isEmpty) {
      _showMessage('Mobile number is not available.');
      return;
    }

    final name = (leadData.leadName ?? leadData.companyName ?? '').trim();
    final message = Uri.encodeComponent(name.isEmpty ? 'Hi' : 'Hi, $name');
    final uri = Uri.parse(
      Platform.isIOS
          ? 'https://wa.me/$number?text=$message'
          : 'whatsapp://send?phone=$number&text=$message',
    );

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        _showMessage('WhatsApp is not available on this device.');
      }
    } catch (error, stackTrace) {
      _logger.e(
        'WhatsApp launch error',
        error: error,
        stackTrace: stackTrace,
      );
      _showMessage('Unable to open WhatsApp.');
    }
  }

  Future<void> addNote(String leadId, String noteText) async {
    if (!_allowMutation()) return;

    final value = noteText.trim();
    if (leadId.isEmpty || value.isEmpty || isActionInProgress) return;

    _setActionState(true);
    try {
      final success = await _updateService.addnotes(leadId, value);
      if (!success) {
        _showMessage('Unable to add comment.');
        return;
      }

      noteController.clear();
      await _loadNotes(leadId);
      notifyListeners();
    } catch (error, stackTrace) {
      _logger.e(
        'Error adding comment',
        error: error,
        stackTrace: stackTrace,
      );
      _showMessage('Unable to add comment.');
    } finally {
      _setActionState(false);
    }
  }

  Future<bool> deleteNote(String leadId, int noteId) async {
    if (!_allowMutation()) return false;
    if (leadId.isEmpty || noteId <= 0 || isActionInProgress) return false;

    _setActionState(true);
    try {
      await _updateService.deletenotes(leadId, noteId);
      await _loadNotes(leadId);
      notifyListeners();
      return true;
    } catch (error, stackTrace) {
      _logger.e(
        'Error deleting comment',
        error: error,
        stackTrace: stackTrace,
      );
      _showMessage('Unable to delete comment.');
      return false;
    } finally {
      _setActionState(false);
    }
  }

  Future<void> changeStatus(String leadId, String status) async {
    if (!_allowMutation()) return;
    if (leadId.isEmpty || status.isEmpty || isActionInProgress) return;

    final previousStatus = leadData.status;
    _setActionState(true);

    try {
      await _updateService.changestatus(leadId, status);
      leadData.status = status;
      notifyListeners();
    } catch (error, stackTrace) {
      leadData.status = previousStatus;
      _logger.e(
        'Error changing Lead status',
        error: error,
        stackTrace: stackTrace,
      );
      _showMessage('Failed to update status.');
    } finally {
      _setActionState(false);
    }
  }

  Future<bool> confirmStatusChange(
      BuildContext context,
      String status,
      ) async {
    if (!canEditLead) return false;

    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change Lead Status'),
        content: Text('Change Lead status to "$status"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    ) ??
        false;
  }

  bool _allowMutation() {
    if (canEditLead) return true;
    _showMessage('This Lead is assigned to you in view-only mode.');
    return false;
  }

  void _setActionState(bool value) {
    isActionInProgress = value;
    notifyListeners();
  }

  String _readableError(Object error) {
    final value = error.toString().replaceFirst('Exception: ', '').trim();
    return value.isEmpty ? 'Unable to load Lead details.' : value;
  }

  void _showMessage(String message) {
    SnackbarService().showSnackbar(
      message: message,
      duration: const Duration(seconds: 2),
    );
  }

  @override
  void dispose() {
    noteController.dispose();
    super.dispose();
  }
}
