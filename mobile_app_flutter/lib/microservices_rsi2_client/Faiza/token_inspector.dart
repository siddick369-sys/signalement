// =============================================================
//  05_FAIZA — Inspection de la structure du jeton JWT
//  Étape 5 du flux RSI 2
// =============================================================
import 'dart:convert';
import 'package:flutter/material.dart';

class TokenInspector extends StatelessWidget {
  final String token;

  const TokenInspector({super.key, required this.token});

  static Map<String, dynamic> decodeJwt(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return {'error': 'Jeton invalide (doit contenir 3 blocs)'};

      String normalize(String s) {
        String res = s.replaceAll('-', '+').replaceAll('_', '/');
        while (res.length % 4 != 0) res += '=';
        return res;
      }

      final header = jsonDecode(utf8.decode(base64Decode(normalize(parts[0]))));
      final payload = jsonDecode(utf8.decode(base64Decode(normalize(parts[1]))));

      return {
        'header': header,
        'payload': payload,
        'signature': '${parts[2].substring(0, parts[2].length > 15 ? 15 : parts[2].length)}...[HMAC-SHA256]',
      };
    } catch (e) {
      return {'error': 'Décodage impossible : $e'};
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = decodeJwt(token);
    final header = info['header'] as Map<String, dynamic>? ?? {};
    final payload = info['payload'] as Map<String, dynamic>? ?? {};

    return Card(
      color: const Color(0xFF1E1E2C),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: const [
                Icon(Icons.vpn_key, color: Colors.amber, size: 20),
                SizedBox(width: 8),
                Text(
                  'Faiza — Structure du Jeton JWT (RFC 7519)',
                  style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(color: Colors.white24, height: 20),
            _badge('1. Header (Algorithme & Type)', '${header['alg'] ?? 'HS256'} (${header['typ'] ?? 'JWT'})', Colors.redAccent),
            const SizedBox(height: 8),
            _badge('2. Payload (Claims)', 'sub: ${payload['sub'] ?? 'N/A'}\nusername: ${payload['username'] ?? 'N/A'}\njti: ${payload['jti'] ?? 'N/A'}', Colors.purpleAccent),
            const SizedBox(height: 8),
            _badge('3. Signature (Clé secrète)', info['signature']?.toString() ?? '...', Colors.cyanAccent),
          ],
        ),
      ),
    );
  }

  Widget _badge(String title, String val, Color c) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: c.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: c.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(val, style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontSize: 11)),
        ],
      ),
    );
  }
}
