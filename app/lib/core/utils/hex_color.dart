import 'package:material_ui/material_ui.dart';

/// Parses a `#RRGGBB` or `#AARRGGBB` string stored in the database.
///
/// Returns `null` when the value is malformed so callers can fall back to a
/// theme token instead of hardcoding a colour.
Color? colorFromHex(String value) {
  String hex = value.trim();
  if (hex.startsWith('#')) {
    hex = hex.substring(1);
  }
  if (hex.length == 6) {
    hex = 'FF$hex';
  }
  if (hex.length != 8) {
    return null;
  }
  final int? parsed = int.tryParse(hex, radix: 16);
  return parsed == null ? null : Color(parsed);
}
