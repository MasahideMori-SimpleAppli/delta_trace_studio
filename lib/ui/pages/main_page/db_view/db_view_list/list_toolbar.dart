import 'package:delta_trace_studio/src/generated/i18n/app_localizations.dart';
import 'package:flutter/material.dart';

/// (en) The toolbar of the list view: the collection and page size selectors,
/// the filters, the sort settings and the operations on the collection.
/// A null callback disables its button.
///
/// (ja) リスト表示のツールバーです。コレクションと1ページの件数の選択、
/// フィルター、並べ替えの設定、コレクションへの操作を持ちます。
/// コールバックが null のボタンは無効になります。
class ListToolbar extends StatelessWidget {
  /// * [collections] : The collection names.
  /// * [selectedTarget] : The selected collection name, or null.
  /// * [onTargetChanged] : Called when another collection is selected.
  /// * [itemsPerPage] : The number of items per page.
  /// * [onItemsPerPageChanged] : Called when the number of items per page is changed.
  /// * [isFilterActive] : Whether the filter is enabled.
  /// * [onFilter] : Opens the filter dialog.
  /// * [isDateFilterActive] : Whether the date filter is enabled.
  /// * [onDateFilter] : Opens the date filter dialog.
  /// * [sortKeys] : The keys that can be used for sorting, in order.
  /// * [sortKey] : The key used for sorting, or null.
  /// * [onSortKeyChanged] : Called when the sort key is changed.
  /// * [sortAscending] : Whether to sort in ascending order.
  /// * [onToggleSortOrder] : Switches between ascending and descending order.
  /// * [onMerge] : Merges collections.
  /// * [onCopyCollection] : Copies the collection under another name.
  /// * [onConvertType] : Converts the type of a key.
  /// * [onMask] : Overwrites the values of keys with a mask value.
  /// * [onRemoveCollection] : Removes the collection.
  const ListToolbar({
    super.key,
    required this.collections,
    required this.selectedTarget,
    required this.onTargetChanged,
    required this.itemsPerPage,
    required this.onItemsPerPageChanged,
    required this.isFilterActive,
    required this.onFilter,
    required this.isDateFilterActive,
    required this.onDateFilter,
    required this.sortKeys,
    required this.sortKey,
    required this.onSortKeyChanged,
    required this.sortAscending,
    required this.onToggleSortOrder,
    required this.onMerge,
    required this.onCopyCollection,
    required this.onConvertType,
    required this.onMask,
    required this.onRemoveCollection,
  });

  final List<String> collections;
  final String? selectedTarget;
  final ValueChanged<String?> onTargetChanged;
  final int itemsPerPage;
  final ValueChanged<int> onItemsPerPageChanged;
  final bool isFilterActive;
  final VoidCallback onFilter;
  final bool isDateFilterActive;
  final VoidCallback onDateFilter;
  final List<String> sortKeys;
  final String? sortKey;
  final ValueChanged<String?> onSortKeyChanged;
  final bool sortAscending;
  final VoidCallback onToggleSortOrder;
  final VoidCallback onMerge;
  final VoidCallback? onCopyCollection;
  final VoidCallback? onConvertType;
  final VoidCallback? onMask;
  final VoidCallback? onRemoveCollection;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    Widget divider() => Container(
      width: 1,
      height: 24,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: colorScheme.outlineVariant,
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Text(l10n.listTarget),
            const SizedBox(width: 8),
            DropdownButton<String>(
              value: selectedTarget,
              hint: Text(l10n.listPleaseSelect),
              items: collections
                  .map(
                    (v) => DropdownMenuItem<String>(value: v, child: Text(v)),
                  )
                  .toList(),
              onChanged: onTargetChanged,
            ),
            const SizedBox(width: 12),
            Text(l10n.listPerPage),
            const SizedBox(width: 8),
            DropdownButton<int>(
              value: itemsPerPage,
              items: const [10, 20, 50, 100, 200]
                  .map((v) => DropdownMenuItem(value: v, child: Text('$v')))
                  .toList(),
              onChanged: (int? v) {
                if (v != null) onItemsPerPageChanged(v);
              },
            ),
            divider(),
            IconButton(
              icon: Icon(
                Icons.filter_list,
                color: isFilterActive ? colorScheme.primary : null,
              ),
              tooltip: l10n.listFilter,
              onPressed: onFilter,
            ),
            IconButton(
              icon: Icon(
                Icons.calendar_month,
                color: isDateFilterActive ? colorScheme.primary : null,
              ),
              tooltip: l10n.dateFilterTitle,
              onPressed: onDateFilter,
            ),
            divider(),
            Text(l10n.listSortBy),
            const SizedBox(width: 4),
            DropdownButton<String?>(
              value: sortKeys.contains(sortKey) ? sortKey : null,
              hint: const Text('-'),
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('-')),
                ...sortKeys.map(
                  (k) => DropdownMenuItem<String?>(value: k, child: Text(k)),
                ),
              ],
              onChanged: onSortKeyChanged,
            ),
            if (sortKey != null)
              IconButton(
                icon: Icon(
                  sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
                ),
                tooltip: sortAscending
                    ? l10n.sortAscending
                    : l10n.sortDescending,
                onPressed: onToggleSortOrder,
              ),
            divider(),
            IconButton(
              icon: const Icon(Icons.merge_type),
              tooltip: l10n.listMerge,
              onPressed: onMerge,
            ),
            IconButton(
              icon: const Icon(Icons.library_add_outlined),
              tooltip: l10n.listCopyCollection,
              onPressed: onCopyCollection,
            ),
            IconButton(
              icon: const Icon(Icons.transform),
              tooltip: l10n.listConvertType,
              onPressed: onConvertType,
            ),
            IconButton(
              icon: const Icon(Icons.visibility_off_outlined),
              tooltip: l10n.listMask,
              onPressed: onMask,
            ),
            IconButton(
              icon: Icon(
                Icons.delete_outline,
                color: onRemoveCollection != null ? colorScheme.error : null,
              ),
              tooltip: l10n.listRemoveCollection,
              onPressed: onRemoveCollection,
            ),
          ],
        ),
      ),
    );
  }
}
