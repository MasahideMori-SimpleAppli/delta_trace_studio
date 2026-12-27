import 'dart:convert';

// ignore: implementation_imports
import 'package:delta_trace_db/src/db/util_non_finite.dart';
import 'package:delta_trace_studio/main.dart';
import 'package:delta_trace_studio/src/generated/i18n/app_localizations.dart';
import 'package:delta_trace_studio/ui/pages/main_page/db_view/db_view_list/collection_actions.dart';
import 'package:delta_trace_studio/ui/pages/main_page/db_view/db_view_list/convert_type_flow.dart';
import 'package:delta_trace_studio/ui/pages/main_page/db_view/db_view_list/date_range_filter.dart';
import 'package:delta_trace_studio/ui/pages/main_page/db_view/db_view_list/filter_data.dart';
import 'package:delta_trace_studio/ui/pages/main_page/db_view/db_view_list/filter_dialog.dart';
import 'package:delta_trace_studio/ui/pages/main_page/db_view/db_view_list/filtered_item.dart';
import 'package:delta_trace_studio/ui/pages/main_page/db_view/db_view_list/list_widgets.dart';
import 'package:delta_trace_studio/ui/pages/main_page/db_view/db_view_list/list_toolbar.dart';
import 'package:delta_trace_studio/ui/pages/main_page/db_view/db_view_list/mask_flow.dart';
import 'package:delta_trace_studio/ui/pages/main_page/db_view/pagination_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class DbViewList extends StatefulWidget {
  const DbViewList({super.key});

  @override
  State createState() => _DbViewListState();
}

class _DbViewListState extends State<DbViewList> {
  static const int _defItemsPerPage = 10;
  int _itemsPerPage = _defItemsPerPage;
  int _pageIndex = 0;
  final ScrollController _scCtrl = ScrollController();
  final _tecSearch = TextEditingController();

  final List<FilteredItem> _filteredItem = [];
  FilterData _filterData = FilterData(null, null);
  String _searchQuery = '';

  DateRangeFilter _dateFilter = const DateRangeFilter();

  String? _sortKey;
  bool _sortAscending = true;
  FilterFormState? _filterFormState;

  bool get _isDateFilterActive => _dateFilter.isActive;

  AppLocalizations get _l10n => AppLocalizations.of(context)!;

  @override
  void dispose() {
    _scCtrl.dispose();
    _tecSearch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _searchFilter();
    final totalPages = _getTotalPages();
    final useFiltered =
        _filterData.isFilterEnabled() ||
        _searchQuery.isNotEmpty ||
        _isDateFilterActive;

    return Column(
      children: [
        _buildToolbar(),
        _buildSearchBar(),
        _buildStatusBar(useFiltered),
        Expanded(
          child: ListView(
            controller: _scCtrl,
            padding: const EdgeInsets.symmetric(vertical: 4),
            children: useFiltered
                ? _getCollectionItemsForFilter(selectedTarget)
                : _getCollectionItemsNonFilter(selectedTarget),
          ),
        ),
        PaginationWidget(
          pageNum: _pageIndex + 1,
          totalPages: totalPages,
          callback: (int selectedPageNum) {
            setState(() {
              _scCtrl.jumpTo(0);
              _pageIndex = selectedPageNum - 1;
            });
          },
        ),
      ],
    );
  }

  Widget _buildStatusBar(bool useFiltered) {
    final l10n = _l10n;
    final chips = <Widget>[];
    if (_searchQuery.isNotEmpty) {
      chips.add(
        ActiveChip(
          label: '"$_searchQuery"',
          onDeleted: () {
            _tecSearch.clear();
            setState(() {
              _searchQuery = '';
              _pageIndex = 0;
            });
          },
        ),
      );
    }
    if (_filterData.isFilterEnabled()) {
      chips.add(
        ActiveChip(
          label: l10n.listFilter,
          onDeleted: () => setState(() {
            _filterData = FilterData(null, null);
            _filterFormState = null;
            _pageIndex = 0;
          }),
        ),
      );
    }
    if (_isDateFilterActive) {
      chips.add(
        ActiveChip(
          label: '${l10n.dateFilterTitle}: ${_dateFilter.key}',
          onDeleted: () => setState(() {
            _dateFilter = DateRangeFilter(useLocal: _dateFilter.useLocal);
            _pageIndex = 0;
          }),
        ),
      );
    }

    if (selectedTarget == null) {
      return chips.isEmpty ? const SizedBox.shrink() : ChipsRow(chips: chips);
    }
    final total = localDB.collection(selectedTarget!).length;
    final countText = useFiltered
        ? l10n.listItemCountFiltered(_filteredItem.length, total)
        : l10n.listItemCount(total);
    return ChipsRow(chips: chips, countText: countText);
  }

  Widget _buildToolbar() {
    final target = selectedTarget;
    return ListToolbar(
      collections: localDB.raw.keys.toList(),
      selectedTarget: target,
      onTargetChanged: (String? s) => setState(() {
        selectedTarget = s;
        _resetFilter();
      }),
      itemsPerPage: _itemsPerPage,
      onItemsPerPageChanged: (int v) => setState(() {
        _itemsPerPage = v;
        _pageIndex = 0;
      }),
      isFilterActive: _filterData.isFilterEnabled(),
      onFilter: _openFilter,
      isDateFilterActive: _isDateFilterActive,
      onDateFilter: _openDateRangeFilter,
      sortKeys: _collectKeys().toList()..sort(),
      sortKey: _sortKey,
      onSortKeyChanged: (String? v) => setState(() {
        _sortKey = v;
        _pageIndex = 0;
      }),
      sortAscending: _sortAscending,
      onToggleSortOrder: () => setState(() {
        _sortAscending = !_sortAscending;
        _pageIndex = 0;
      }),
      onMerge: _merge,
      onCopyCollection: target == null ? null : () => _copyCollection(target),
      onConvertType: target == null ? null : () => _convertType(target),
      onMask: target == null ? null : () => _mask(target),
      onRemoveCollection: target == null ? null : _removeCollection,
    );
  }

  Widget _buildSearchBar() {
    final l10n = _l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: TextField(
        controller: _tecSearch,
        decoration: InputDecoration(
          hintText: l10n.listSearchHint,
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _tecSearch.clear();
                    setState(() {
                      _searchQuery = '';
                      _pageIndex = 0;
                    });
                  },
                )
              : null,
          isDense: true,
          border: const OutlineInputBorder(),
        ),
        onChanged: (v) {
          setState(() {
            _searchQuery = v.trim().toLowerCase();
            _pageIndex = 0;
          });
        },
      ),
    );
  }

  void _resetFilter() {
    _pageIndex = 0;
    _filteredItem.clear();
    _filterData = FilterData(null, null);
    _searchQuery = '';
    _tecSearch.clear();
    _dateFilter = const DateRangeFilter();
    _sortKey = null;
    _sortAscending = true;
    _filterFormState = null;
  }

  bool _matchesSearch(Map<String, dynamic> item) {
    if (_searchQuery.isEmpty) return true;
    return jsonEncode(
      UtilNonFinite.encode(item, strict: false),
    ).toLowerCase().contains(_searchQuery);
  }

  void _searchFilter() {
    if (!_filterData.isFilterEnabled() &&
        _searchQuery.isEmpty &&
        !_isDateFilterActive) {
      return;
    }
    _filteredItem.clear();
    if (selectedTarget == null) return;
    int index = 0;
    for (Map<String, dynamic> i in localDB.collection(selectedTarget!).raw) {
      bool passesFilter = true;
      if (_filterData.isFilterEnabled()) {
        if (_filterData.node1 != null && _filterData.node2 == null) {
          passesFilter = _filterData.node1!.evaluate(i);
        } else if (_filterData.node1 == null && _filterData.node2 != null) {
          passesFilter = _filterData.node2!.evaluate(i);
        } else if (_filterData.node1 != null && _filterData.node2 != null) {
          passesFilter =
              _filterData.node1!.evaluate(i) && _filterData.node2!.evaluate(i);
        }
      }
      if (passesFilter && _matchesSearch(i) && _dateFilter.matches(i)) {
        _filteredItem.add(FilteredItem(index, i));
      }
      index += 1;
    }
  }

  Set<String> _collectKeys() {
    if (selectedTarget == null) return {};
    final keys = <String>{};
    for (final item in localDB.collection(selectedTarget!).raw) {
      keys.addAll(item.keys);
    }
    return keys;
  }

  int _compareValues(dynamic a, dynamic b) {
    if (a == null && b == null) return 0;
    if (a == null) return 1;
    if (b == null) return -1;
    if (a is num && b is num) return a.compareTo(b);
    return a.toString().compareTo(b.toString());
  }

  List<FilteredItem> _sortedFilteredItems() {
    if (_sortKey == null) return _filteredItem;
    final sorted = List<FilteredItem>.from(_filteredItem);
    sorted.sort(
      (a, b) =>
          _compareValues(a.item[_sortKey!], b.item[_sortKey!]) *
          (_sortAscending ? 1 : -1),
    );
    return sorted;
  }

  Future<void> _openDateRangeFilter() async {
    final result = await showDateRangeFilterDialog(
      context,
      keys: _collectKeys().toList()..sort(),
      initial: _dateFilter,
    );
    if (result == null) return;
    setState(() {
      _dateFilter = result;
      _pageIndex = 0;
    });
  }

  Future<void> _openFilter() async {
    final result =
        await showDialog<({FilterData filterData, FilterFormState formState})>(
          context: context,
          barrierDismissible: false,
          builder: (context) => FilterDialog(
            initial: _filterFormState,
            availableKeys: (_collectKeys().toList()..sort()),
          ),
        );
    if (result == null) return;
    setState(() {
      _filterData = result.filterData;
      _filterFormState = result.formState;
      _pageIndex = 0;
    });
  }

  Future<void> _convertType(String target) async {
    final changed = await convertTypeFlow(
      context,
      target,
      _collectKeys().toList()..sort(),
    );
    if (changed && mounted) setState(_searchFilter);
  }

  Future<void> _copyCollection(String target) async {
    final String? name = await copyCollectionFlow(context, target);
    if (name == null || !mounted) return;
    setState(() {
      selectedTarget = name;
      _resetFilter();
    });
  }

  Future<void> _mask(String target) async {
    final masked = await maskFlow(context, target);
    if (masked && mounted) setState(_searchFilter);
  }

  int _getTotalPages() {
    final useFiltered =
        _filterData.isFilterEnabled() ||
        _searchQuery.isNotEmpty ||
        _isDateFilterActive;
    int total = selectedTarget == null
        ? 1
        : useFiltered
        ? (_filteredItem.length / _itemsPerPage).ceil()
        : (localDB.collection(selectedTarget!).length / _itemsPerPage).ceil();
    return total == 0 ? 1 : total;
  }

  List<Widget> _getCollectionItemsForFilter(String? target) {
    if (target == null) {
      return [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(_l10n.listPleaseSelectCollection),
        ),
      ];
    }
    final offset = _pageIndex * _itemsPerPage;
    final items = _sortedFilteredItems()
        .skip(offset)
        .take(_itemsPerPage)
        .toList();
    return items.map((item) {
      final itemNumInDb = item.index + 1;
      final jsonStr = const JsonEncoder.withIndent(
        '  ',
      ).convert(UtilNonFinite.encode(item.item, strict: false));
      return ItemCard(
        itemNum: itemNumInDb,
        jsonStr: jsonStr,
        onEdit: () => _editItem(target, item.index, jsonStr),
        onCopy: () => _copyToClipboard(jsonStr),
      );
    }).toList();
  }

  List<Widget> _getCollectionItemsNonFilter(String? target) {
    if (target == null) {
      return [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(_l10n.listPleaseSelectCollection),
        ),
      ];
    }
    final raw = localDB.collection(target).raw;
    final indexed = List.generate(raw.length, (i) => (i, raw[i]));
    if (_sortKey != null) {
      indexed.sort(
        (a, b) =>
            _compareValues(a.$2[_sortKey!], b.$2[_sortKey!]) *
            (_sortAscending ? 1 : -1),
      );
    }
    final offset = _pageIndex * _itemsPerPage;
    final page = indexed.skip(offset).take(_itemsPerPage).toList();
    return page.map((entry) {
      final originalIndex = entry.$1;
      final item = entry.$2;
      final jsonStr = const JsonEncoder.withIndent(
        '  ',
      ).convert(UtilNonFinite.encode(item, strict: false));
      return ItemCard(
        itemNum: originalIndex + 1,
        jsonStr: jsonStr,
        onEdit: () => _editItem(target, originalIndex, jsonStr),
        onCopy: () => _copyToClipboard(jsonStr),
      );
    }).toList();
  }

  Future<void> _editItem(String target, int index, String jsonStr) async {
    final newItem = await showEditItemDialog(context, jsonStr);
    if (newItem == null || !mounted) return;
    setState(() {
      localDB.collection(target).raw[index] = newItem;
    });
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(_l10n.listCopied)));
  }

  Future<void> _merge() async {
    final String? output = await mergeFlow(context, selectedTarget);
    if (output == null || !mounted) return;
    setState(() => selectedTarget = output);
  }

  Future<void> _removeCollection() async {
    if (!await removeCollectionFlow(context, selectedTarget!) || !mounted) {
      return;
    }
    setState(() {
      selectedTarget = null;
      _resetFilter();
    });
  }
}
