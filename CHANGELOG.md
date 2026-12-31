## 1.5.2 (2026-12-31)

* Updated delta_trace_db to 0.12.0. The features of the editor have not changed.

## 1.5.1 (2026-12-30)

* Updated delta_trace_db to 0.11.4. The features of the editor have not changed.

## 1.5.0 (2026-12-29)

* AES-GCM encryption and decryption are now much faster with 128 bit and 256 bit keys (`webcrypto` is used).
  Encrypted files of earlier versions can still be opened.
* The length of the key can now be selected when exporting an encrypted file. Previously, it was decided by the entered key.
* A dialog is now shown before a slow process: with a 192 bit key, or if the page was not opened with https or localhost.
* Dart 3.13.3 or later is now required to build.

## 1.4.5 (2026-12-29)

* Updated delta_trace_db to 0.11.3. The features of the editor have not changed.

## 1.4.4 (2026-12-29)

* Updated delta_trace_db to 0.11.2. The features of the editor have not changed.

## 1.4.3 (2026-12-28)

* Updated delta_trace_db to 0.11.1. The features of the editor have not changed.

## 1.4.2 (2026-12-28)

* Updated delta_trace_db to 0.10.1.
* CSV export: a collection can now be exported even if a list or a map in it contains `NaN` or `Infinity`.
  They are written in the same form as in the saved files, e.g. `{"$float":"NaN"}`.
* Bulk conversion to JSON: values in this form are converted back to `NaN` and `Infinity`.
* Bulk conversion to double: the strings `NaN`, `Infinity` and `-Infinity` can now be converted. Numbers that are too
  large for a double (e.g. `1e999`) are still rejected.

## 1.4.1 (2026-12-28)

* Updated delta_trace_db to 0.10.0.
* Data that contains `NaN` or `Infinity` can now be shown, searched, copied, edited and saved. They are shown in the same
  form as in the saved files, e.g. `{"$float": "NaN"}`, and this form can also be entered when editing an item or
  as a JSON mask value.
* Query: the results of some queries changed, e.g. `datetime_` conditions, paging and merge.
  See the changelog of delta_trace_db 0.10.0.

## 1.4.0 (2026-12-27)

* CSV import: when the collection already exists, the rows can now be added without duplicates instead of replacing
  the contents. A row is skipped if the values of all selected keys already exist.

## 1.3.2 (2026-12-27)

* Updated delta_trace_db to 0.9.0.
* Query: `skipDuplicateKeys` can be used in the add and addCsv queries to skip items that already exist.
* Query: with `auto_`, strings can now be compared in magnitude, and lists and maps are compared by their contents.
  Sorting keeps the order of items with equal values.
* Query: an update, delete or add query that fails no longer changes the data or leaves an empty collection.

## 1.3.1 (2026-12-26)

* Updated delta_trace_db to 0.8.1.
* Query: the merge query can now be run. Previously it always failed with an error (DeltaTraceDB 0.8.1).

## 1.3.0 (2026-12-26)

* Updated delta_trace_db to 0.8.0.
* Added copying of a collection under another name.
* Added masking: the values of the selected keys, including nested keys, are overwritten in all items
  of a collection, e.g. to hide personal information. The keys can also be added to items that do not
  have them, so that it is not possible to tell which items had a value.
* Query: the copyCollection, mask and getKeys queries can be run.
* Merge: a failed merge no longer leaves an empty output collection (DeltaTraceDB 0.8.0).

## 1.2.0 (2026-12-01)

* Updated delta_trace_db to 0.7.0.
* Added CSV export of a collection (the button next to the DB export button).
  Nested data is written as JSON text in one cell. A BOM can be added, and line breaks in values
  can be replaced with spaces for applications that cannot read them.
* Convert key type: added JSON (Map / List), which converts JSON text such as the cells of nested data
  in an exported CSV back to maps and lists.
* Query: running a query other than add on a collection that does not exist no longer creates
  an empty collection (DeltaTraceDB 0.6.0).

## 1.1.2 (2026-11-20)

* Updated delta_trace_db to 0.5.0.
* CSV import: importing into an existing collection that has no items no longer shows a failure message
  even though the items were added.
* Filter: date-times without a time zone are no longer shifted on a machine with daylight saving time.

## 1.1.1 (2026-11-18)

* Updated delta_trace_db to 0.4.0.
* CSV import: the CSV is checked with UtilCsv of DeltaTraceDB (the error messages are unchanged),
  and is added with the addCsv / clearAddCsv queries, so the query that contains the CSV text is recorded.

## 1.1.0 (2026-11-15)

* Updated delta_trace_db to 0.3.0.
* Filter: added Decimal and Rational types. Date-times are parsed with the same strict rules as
  DeltaTraceDB, and inputs without a time zone are treated as UTC.
* Added CSV import (UTF-8 only). Each row becomes an item of {header: cell text} in a new or replaced collection.
* Added conversion of a key's values to int / double / bool / String.

## 1.0.1 (2026-05-02)

* The filters are now always reset when a DB is imported again.

## 1.0.0 (2026-05-02)

* For delta_trace_db 0.1.6. Significant improvements to the product level.
