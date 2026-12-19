// =============================================================
//  SERVICE API ADMINISTRATION & MODÉRATION (P2)
// =============================================================
import 'dart:convert';
import '../config/api_config.dart';
import '../models/signalement.dart';
import 'secure_http/secure_http.dart';

class AdminStats {
  const AdminStats({
    required this.total,
    required this.byStatus,
    required this.byUrgence,
    required this.urgentOpen,
  });

  final int total;
  final Map<String, int> byStatus;
  final Map<String, int> byUrgence;
  final int urgentOpen;

  factory AdminStats.fromJson(Map<String, dynamic> json) {
    Map<String, int> parseMap(dynamic raw) {
      if (raw is Map) {
        return raw.map((k, v) => MapEntry(k.toString(), (v as num?)?.toInt() ?? 0));
      }
      return {};
    }

    return AdminStats(
      total: (json['total'] as num?)?.toInt() ?? 0,
      byStatus: parseMap(json['by_status']),
      byUrgence: parseMap(json['by_urgence']),
      urgentOpen: (json['urgent_open'] as num?)?.toInt() ?? 0,
    );
  }
}

class AdminUserSummary {
  const AdminUserSummary({
    required this.id,
    required this.username,
    required this.role,
    required this.createdAt,
  });

  final String id;
  final String username;
  final String role;
  final String createdAt;

  factory AdminUserSummary.fromJson(Map<String, dynamic> json) => AdminUserSummary(
        id: json['id']?.toString() ?? '',
        username: json['username']?.toString() ?? '',
        role: (json['role']?.toString() ?? 'citizen').toLowerCase(),
        createdAt: json['created_at']?.toString() ?? '',
      );
}

class AdminActionResult {
  const AdminActionResult({
    required this.ok,
    this.statusCode = 200,
    this.message,
    this.updatedSignalement,
  });

  final bool ok;
  final int statusCode;
  final String? message;
  final Signalement? updatedSignalement;
}

class AdminService {
  static Map<String, String> _headers(String token) => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

  static Future<AdminStats?> fetchStats(String token) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/admin/stats');
    final resp = await SecureHttp.client
        .get(uri, headers: _headers(token))
        .timeout(const Duration(seconds: 15));
    if (resp.statusCode == 200) {
      return AdminStats.fromJson(jsonDecode(resp.body) as Map<String, dynamic>);
    }
    return null;
  }

  static Future<({List<Signalement> items, int total, int statusCode})> fetchSignalements({
    required String token,
    int page = 1,
    int perPage = 20,
    String status = '',
    String type = '',
    String urgence = '',
    String query = '',
  }) async {
    final params = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      if (status.isNotEmpty) 'status': status,
      if (type.isNotEmpty) 'type': type,
      if (urgence.isNotEmpty) 'urgence': urgence,
      if (query.trim().isNotEmpty) 'q': query.trim(),
    };
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/admin/signalements')
        .replace(queryParameters: params);
    final resp = await SecureHttp.client
        .get(uri, headers: _headers(token))
        .timeout(const Duration(seconds: 15));
    if (resp.statusCode == 200) {
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final list = (data['signalements'] as List? ?? [])
          .map((e) => Signalement.fromJson(e as Map<String, dynamic>))
          .toList();
      return (
        items: list,
        total: (data['total'] as num?)?.toInt() ?? list.length,
        statusCode: 200,
      );
    }
    return (items: <Signalement>[], total: 0, statusCode: resp.statusCode);
  }

  static Future<AdminActionResult> updateStatus({
    required String token,
    required String signalementId,
    required String newStatus,
    String? comment,
    String? reason,
    String? resolutionPhotoUrl,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/signalements/$signalementId/status');
    final body = <String, dynamic>{
      'status': newStatus,
      if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim(),
      if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      if (resolutionPhotoUrl != null && resolutionPhotoUrl.trim().isNotEmpty)
        'resolution_photo_url': resolutionPhotoUrl.trim(),
    };
    final resp = await SecureHttp.client
        .patch(uri, headers: _headers(token), body: jsonEncode(body))
        .timeout(const Duration(seconds: 15));
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode == 200) {
      final sigJson = data['signalement'] as Map<String, dynamic>?;
      return AdminActionResult(
        ok: true,
        statusCode: 200,
        message: data['message']?.toString(),
        updatedSignalement: sigJson != null ? Signalement.fromJson(sigJson) : null,
      );
    }
    return AdminActionResult(
      ok: false,
      statusCode: resp.statusCode,
      message: data['error']?.toString() ?? 'Erreur serveur (${resp.statusCode})',
    );
  }

  static Future<({List<AdminUserSummary> users, int total, int statusCode})> fetchUsers({
    required String token,
    int page = 1,
    int perPage = 20,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/admin/users?page=$page&per_page=$perPage');
    final resp = await SecureHttp.client
        .get(uri, headers: _headers(token))
        .timeout(const Duration(seconds: 15));
    if (resp.statusCode == 200) {
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final list = (data['users'] as List? ?? [])
          .map((e) => AdminUserSummary.fromJson(e as Map<String, dynamic>))
          .toList();
      return (
        users: list,
        total: (data['total'] as num?)?.toInt() ?? list.length,
        statusCode: 200,
      );
    }
    return (users: <AdminUserSummary>[], total: 0, statusCode: resp.statusCode);
  }

  static Future<AdminActionResult> updateUserRole({
    required String token,
    required String userId,
    required String newRole,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/admin/users/$userId/role');
    final resp = await SecureHttp.client
        .patch(uri, headers: _headers(token), body: jsonEncode({'role': newRole}))
        .timeout(const Duration(seconds: 15));
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    return AdminActionResult(
      ok: resp.statusCode == 200,
      statusCode: resp.statusCode,
      message: (resp.statusCode == 200 ? data['message'] : data['error'])?.toString(),
    );
  }

  static Future<({bool ok, int statusCode, String csv, bool truncated, String? error})> exportCsv({
    required String token,
    String status = '',
    String urgence = '',
    String query = '',
  }) async {
    final params = <String, String>{
      if (status.isNotEmpty) 'status': status,
      if (urgence.isNotEmpty) 'urgence': urgence,
      if (query.trim().isNotEmpty) 'q': query.trim(),
    };
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/admin/signalements/export')
        .replace(queryParameters: params.isEmpty ? null : params);
    final resp = await SecureHttp.client
        .get(uri, headers: {'Authorization': 'Bearer $token'})
        .timeout(const Duration(seconds: 20));
    if (resp.statusCode == 200) {
      final truncated =
          resp.headers['x-export-truncated']?.toLowerCase() == 'true';
      return (
        ok: true,
        statusCode: 200,
        csv: resp.body,
        truncated: truncated,
        error: null,
      );
    }
    return (
      ok: false,
      statusCode: resp.statusCode,
      csv: '',
      truncated: false,
      error: 'HTTP ${resp.statusCode}',
    );
  }
}
