// =============================================================
//  Service centralisé P7 :
//  - Profil & avatar utilisateur
//  - Notifications (lecture, préférences, tokens Push FCM)
//  - Chat privé avec consentement obligatoire & blocage
//  - Signalement d'utilisateurs & modération administrative
// =============================================================
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../microservices_rsi2_client/Kratos/auth_interceptor.dart';
import 'local_cache_service.dart';
import 'photo_picker/photo_picker_models.dart';

class P7ApiException implements Exception {
  final int statusCode;
  final String message;
  const P7ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class P7ApiService {
  final String? token;
  final AuthorizedHttpClient _client;

  P7ApiService({required this.token}) : _client = AuthorizedHttpClient(token: token);

  Map<String, dynamic> _decode(http.Response res) {
    Map<String, dynamic> body = {};
    try {
      body = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {}
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return body;
    }
    throw P7ApiException(
      res.statusCode,
      body['error']?.toString() ?? 'Erreur serveur (${res.statusCode})',
    );
  }

  // ==================== PROFIL & AVATAR (LOT C) ====================
  Future<Map<String, dynamic>> getMyProfile({bool forceRefresh = false}) async {
    return LocalCacheService.instance.getOrFetch<Map<String, dynamic>>(
      'profile:me',
      () async {
        final res = await _client.get('/api/users/me/profile');
        final data = _decode(res);
        return (data['profile'] as Map<String, dynamic>?) ?? {};
      },
      ttl: const Duration(minutes: 2),
      forceRefresh: forceRefresh,
    );
  }

  Future<String> uploadAvatar(AppPhotoItem photo) async {
    final file = http.MultipartFile.fromBytes(
      'avatar',
      photo.bytes,
      filename: photo.name.isNotEmpty ? photo.name : 'avatar.jpg',
    );
    final streamed = await _client.uploadMultipart('/api/users/me/avatar', [file]);
    final respStr = await streamed.stream.bytesToString();
    Map<String, dynamic> data = {};
    try {
      data = jsonDecode(respStr) as Map<String, dynamic>;
    } catch (_) {}
    if (streamed.statusCode >= 200 && streamed.statusCode < 300) {
      LocalCacheService.instance.invalidate('profile:me');
      return data['avatar_url']?.toString() ?? '';
    }
    throw P7ApiException(
      streamed.statusCode,
      data['error']?.toString() ?? 'Échec du téléversement de l\'avatar',
    );
  }

  Future<void> deleteAvatar() async {
    final res = await _client.delete('/api/users/me/avatar');
    _decode(res);
    LocalCacheService.instance.invalidate('profile:me');
  }

  // ==================== NOTIFICATIONS & PUSH (LOT E) ====================
  Future<void> updateNotificationPreferences(bool enabled) async {
    final res = await _client.patch(
      '/api/notifications/preferences',
      {'notifications_enabled': enabled},
    );
    _decode(res);
    LocalCacheService.instance.invalidate('profile:me');
  }

  Future<void> registerPushToken(String fcmToken, {String platform = 'android'}) async {
    final res = await _client.post('/api/notifications/push-token', {
      'token': fcmToken,
      'platform': platform,
    });
    _decode(res);
  }

  Future<void> markNotificationRead(String id) async {
    final res = await _client.patch('/api/notifications/$id/read', {});
    _decode(res);
  }

  Future<void> markAllNotificationsRead(List<String> ids) async {
    final res = await _client.post('/api/notifications/read-all', {'ids': ids});
    _decode(res);
  }

  // ==================== CHAT AVEC CONSENTEMENT (LOT F) ====================
  Future<List<Map<String, dynamic>>> listConversations() async {
    final res = await _client.get('/api/chat/conversations');
    final data = _decode(res);
    return (data['conversations'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<Map<String, dynamic>> requestConversation(String recipientId, {String? signalementId}) async {
    final res = await _client.post('/api/chat/conversations', {
      'recipient_id': recipientId,
      if (signalementId != null && signalementId.isNotEmpty) 'signalement_id': signalementId,
    });
    final data = _decode(res);
    return Map<String, dynamic>.from(data['conversation'] as Map);
  }

  Future<void> respondConversation(String conversationId, String decision) async {
    final res = await _client.post(
      '/api/chat/conversations/$conversationId/respond',
      {'decision': decision},
    );
    _decode(res);
  }

  Future<void> closeConversation(String conversationId) async {
    final res = await _client.post('/api/chat/conversations/$conversationId/close', {});
    _decode(res);
  }

  Future<Map<String, dynamic>> listMessages(String conversationId, {int page = 1}) async {
    final res = await _client.get('/api/chat/conversations/$conversationId/messages?page=$page&per_page=30');
    return _decode(res);
  }

  Future<Map<String, dynamic>> sendMessage(String conversationId, String body) async {
    final res = await _client.post(
      '/api/chat/conversations/$conversationId/messages',
      {'body': body},
    );
    final data = _decode(res);
    return Map<String, dynamic>.from(data['message'] as Map);
  }

  Future<void> blockUser(String userId) async {
    final res = await _client.post('/api/users/$userId/block', {});
    _decode(res);
  }

  Future<void> unblockUser(String userId) async {
    final res = await _client.delete('/api/users/$userId/block');
    _decode(res);
  }

  Future<List<Map<String, dynamic>>> listBlockedUsers() async {
    final res = await _client.get('/api/users/me/blocks');
    final data = _decode(res);
    return (data['blocks'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  // ==================== SIGNALEMENT & MODÉRATION UTILISATEURS (LOT G) ====================
  Future<void> reportUser({
    required String reportedUserId,
    required String reason,
    String description = '',
  }) async {
    final res = await _client.post('/api/user-reports', {
      'reported_user_id': reportedUserId,
      'reason': reason,
      'description': description,
    });
    _decode(res);
  }

  Future<List<Map<String, dynamic>>> adminListUserReports({String? status}) async {
    final query = (status != null && status.isNotEmpty) ? '?status=$status' : '';
    final res = await _client.get('/api/admin/user-reports$query');
    final data = _decode(res);
    return (data['reports'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<void> adminUpdateUserReportStatus(String reportId, String status, {String note = ''}) async {
    final res = await _client.patch('/api/admin/user-reports/$reportId/status', {
      'status': status,
      'decision_note': note,
    });
    _decode(res);
  }

  Future<void> adminSanctionUser({
    required String userId,
    required String action,
    required String reason,
    int? durationHours,
    String? reportId,
  }) async {
    final res = await _client.post('/api/admin/users/$userId/sanction', {
      'action': action,
      'reason': reason,
      if (durationHours != null) 'duration_hours': durationHours,
      if (reportId != null && reportId.isNotEmpty) 'report_id': reportId,
    });
    _decode(res);
  }
}
