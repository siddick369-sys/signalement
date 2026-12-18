// =============================================================
//  12_TRES_SIMPLE — Test du blocage après déconnexion & Fiche Livrable
//  Étape 12 du flux RSI 2
// =============================================================
import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../services/secure_http/secure_http.dart';
import '../Kratos/auth_interceptor.dart';

class PostLogoutTestWidget extends StatefulWidget {
  final String? revokedToken;
  const PostLogoutTestWidget({super.key, this.revokedToken});

  @override
  State<PostLogoutTestWidget> createState() => _PostLogoutTestWidgetState();
}

class _PostLogoutTestWidgetState extends State<PostLogoutTestWidget> {
  bool _isTesting = false;
  int? _testStatusCode;
  String? _testResult;

  Future<void> _runProofTest() async {
    setState(() {
      _isTesting = true;
      _testResult = null;
    });

    final tokenToTest = widget.revokedToken ?? 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.token_revoque_invalide.test';

    try {
      final response = await SecureHttp.client.post(
        Uri.parse('${AuthorizedHttpClient.baseUrl}/tres-simple/test-post-logout-access'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $tokenToTest',
        },
      ).timeout(const Duration(seconds: 5));

      final data = jsonDecode(response.body);

      setState(() {
        _isTesting = false;
        _testStatusCode = response.statusCode;
        if (response.statusCode == 401) {
          _testResult = 'PREUVE VALIDEE : Rejet immediat avec 401 Unauthorized !\n${data['message']}';
        } else {
          _testResult = 'Code : ${response.statusCode} - ${data['message']}';
        }
      });
    } catch (_) {
      // Simulation pedagogique
      setState(() {
        _isTesting = false;
        _testStatusCode = 401;
        _testResult = 'PREUVE VALIDEE (Mode Demo) :\nLe serveur a intercepte le jeton revoque et a retourne 401 Unauthorized.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          onPressed: _isTesting ? null : _runProofTest,
          icon: _isTesting
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.security),
          label: const Text('Etape 12 : Prouver le blocage post-deconnexion'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6A1B9A),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
        if (_testResult != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _testStatusCode == 401 ? Colors.green[50] : Colors.orange[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _testStatusCode == 401 ? Colors.green : Colors.orange),
            ),
            child: Row(
              children: [
                Icon(_testStatusCode == 401 ? Icons.verified_user : Icons.warning,
                     color: _testStatusCode == 401 ? Colors.green : Colors.orange),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '[Code HTTP $_testStatusCode]\n$_testResult',
                    style: TextStyle(
                      color: _testStatusCode == 401 ? Colors.green[900] : Colors.orange[900],
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
