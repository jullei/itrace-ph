import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/scam_alert.dart';
import 'scam_alert_source.dart';

/// Reads only the approved public fields returned by public_scam_alerts().
class SupabaseScamAlertSource implements ScamAlertSource {
  SupabaseScamAlertSource(
    this._client, {
    this._timeout = const Duration(seconds: 15),
  });

  final SupabaseClient _client;
  final Duration _timeout;

  @override
  Future<List<ScamAlert>> loadAlerts() async {
    try {
      final dynamic result = await _client
          .rpc('public_scam_alerts')
          .timeout(_timeout);
      if (result is! List) {
        throw const FormatException('Expected a list of public scam alerts.');
      }

      return [
        for (final (index, row) in result.indexed)
          _parseAlert(row, recency: index),
      ];
    } on PostgrestException {
      throw const ScamAlertLoadFailure();
    } on http.ClientException {
      throw const ScamAlertLoadFailure();
    } on TimeoutException {
      throw const ScamAlertLoadFailure();
    } on FormatException {
      throw const ScamAlertLoadFailure();
    }
  }

  static ScamAlert _parseAlert(Object? value, {required int recency}) {
    if (value is! Map) {
      throw const FormatException('A public scam alert is not an object.');
    }
    final Map<String, dynamic> row = Map<String, dynamic>.from(value);
    final String categoryLabel = _requiredString(row, 'category');
    final ScamAlertCategory category = ScamAlertCategory.values.firstWhere(
      (item) => item.label.toLowerCase() == categoryLabel.toLowerCase(),
      orElse: () =>
          throw FormatException('Unknown scam alert category: $categoryLabel'),
    );
    final String statusValue = _requiredString(row, 'status').toLowerCase();
    final ScamAlertStatus status = ScamAlertStatus.values.firstWhere(
      (item) => item.name == statusValue,
      orElse: () => throw FormatException('Unknown scam alert status.'),
    );
    final Object? updatedValue = row['updated_at'];
    final DateTime? updatedAt = updatedValue is String
        ? DateTime.tryParse(updatedValue)
        : null;
    if (updatedAt == null) {
      throw const FormatException('A public scam alert has no valid date.');
    }

    return ScamAlert(
      reference: row['reference_no'] as String?,
      category: category,
      status: status,
      title: _requiredString(row, 'title'),
      summary: _requiredString(row, 'summary'),
      updatedLabel: _formatDate(updatedAt),
      reportCount: _requiredInt(row, 'report_count'),
      recency: recency,
    );
  }

  static String _requiredString(Map<String, dynamic> row, String key) {
    final Object? value = row[key];
    if (value is String && value.trim().isNotEmpty) return value;
    throw FormatException('A public scam alert has no valid $key.');
  }

  static int _requiredInt(Map<String, dynamic> row, String key) {
    final Object? value = row[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    throw FormatException('A public scam alert has no valid $key.');
  }

  static String _formatDate(DateTime value) {
    const List<String> months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final DateTime local = value.toLocal();
    return '${months[local.month - 1]} ${local.day}, ${local.year}';
  }
}
