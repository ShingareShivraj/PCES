import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocation/model/list_lead_model.dart';
import 'package:geolocation/services/list_lead_services.dart';
import 'package:stacked/stacked.dart';

import 'package:geolocation/screens/lead_screen/add_lead_screen/add_lead_screen.dart';
import 'package:geolocation/screens/lead_screen/update_screen/update_screen.dart';

class LeadListViewModel extends BaseViewModel {
  LeadListViewModel({ListLeadServices? service})
      : _service = service ?? ListLeadServices();

  final ListLeadServices _service;
  final List<ListLeadModel> _loadedLeads = [];
  Timer? _searchDebounce;

  List<ListLeadModel> filterleadlist = [];
  List<String> territories = [];

  String selectedView = 'all';
  String selectedTerritory = '';
  String searchText = '';
  String? errorMessage;

  int createdCount = 0;
  int assignedCount = 0;
  int total = 0;
  int _page = 1;
  static const int _pageLength = 20;

  bool hasMore = false;
  bool isRefreshing = false;
  bool isLoadingMore = false;

  bool get hasActiveFilters {
    return selectedView != 'all' || selectedTerritory.isNotEmpty;
  }

  bool get hasLeads => filterleadlist.isNotEmpty;

  String get emptyTitle {
    if (searchText.isNotEmpty) return 'No matching leads';
    if (selectedView == 'assigned') return 'No assigned leads';
    if (selectedView == 'created') return 'No leads created by you';
    return 'No leads available';
  }

  String get emptyMessage {
    if (searchText.isNotEmpty || hasActiveFilters) {
      return 'Try changing your search or filters.';
    }
    return 'Create your first lead to get started.';
  }

  Future<void> initialise() async {
    setBusy(true);
    errorMessage = null;

    try {
      await Future.wait([
        _loadTerritories(),
        _loadFirstPage(),
      ]);
    } catch (error) {
      errorMessage = _readableError(error);
    } finally {
      setBusy(false);
    }
  }

  Future<void> _loadTerritories() async {
    try {
      territories = await _service.fetchterritory();
      territories.sort(
            (first, second) => first.toLowerCase().compareTo(second.toLowerCase()),
      );
    } catch (_) {
      // Territory loading must not block the Lead list.
      territories = [];
    }
  }

  Future<void> _loadFirstPage() async {
    _page = 1;

    final result = await _service.fetchLeadPage(
      search: searchText,
      territory: selectedTerritory,
      view: selectedView,
      page: _page,
      pageLength: _pageLength,
    );

    _loadedLeads
      ..clear()
      ..addAll(result.leads);

    _applyResult(result);
  }

  Future<void> refresh() async {
    if (isRefreshing) return;

    isRefreshing = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _loadFirstPage();
    } catch (error) {
      errorMessage = _readableError(error);
    } finally {
      isRefreshing = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (!hasMore || isLoadingMore || isBusy || isRefreshing) return;

    isLoadingMore = true;
    notifyListeners();

    try {
      final nextPage = _page + 1;
      final result = await _service.fetchLeadPage(
        search: searchText,
        territory: selectedTerritory,
        view: selectedView,
        page: nextPage,
        pageLength: _pageLength,
      );

      _page = nextPage;
      _loadedLeads.addAll(result.leads);
      _applyResult(result, append: true);
    } catch (error) {
      errorMessage = _readableError(error);
    } finally {
      isLoadingMore = false;
      notifyListeners();
    }
  }

  void _applyResult(LeadListResult result, {bool append = false}) {
    total = result.total;
    hasMore = result.hasMore;
    createdCount = result.createdCount;
    assignedCount = result.assignedCount;
    filterleadlist = List<ListLeadModel>.unmodifiable(_loadedLeads);

    if (!append) {
      _page = result.page;
    }
  }

  void filterBySearch(String value) {
    searchText = value.trim();
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), refresh);
  }

  Future<void> clearSearch() async {
    if (searchText.isEmpty) return;
    _searchDebounce?.cancel();
    searchText = '';
    await refresh();
  }

  Future<void> selectView(String view) async {
    if (view == selectedView || !{'all', 'created', 'assigned'}.contains(view)) {
      return;
    }

    selectedView = view;
    await refresh();
  }

  Future<void> selectTerritory(String? territory) async {
    final value = territory?.trim() ?? '';
    if (value == selectedTerritory) return;

    selectedTerritory = value;
    await refresh();
  }

  Future<void> clearFilters() async {
    if (!hasActiveFilters) return;
    selectedView = 'all';
    selectedTerritory = '';
    await refresh();
  }

  Future<void> retry() async {
    if (filterleadlist.isEmpty) {
      await initialise();
    } else {
      await refresh();
    }
  }

  Future<void> onRowClick(
      BuildContext context,
      ListLeadModel lead,
      ) async {
    if (lead.name.trim().isEmpty) return;

    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => UpdateLeadScreen(
          updateId: lead.name,
        ),
      ),
    );

    if (result == true) {
      await refresh();
    }
  }

  Future<void> createLead(BuildContext context) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => const AddLeadScreen(
          leadId: '',
        ),
      ),
    );

    if (result == true) {
      await refresh();
    }
  }

  String _readableError(Object error) {
    final value = error.toString().replaceFirst('Exception: ', '').trim();
    return value.isEmpty ? 'Unable to load Leads. Please try again.' : value;
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
}
