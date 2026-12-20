# P7_1_FCM_AUDIT — Audit du mécanisme Push FCM HTTP v1 (LOT 4)

**Fichier audité :** [p7_features.py](file:///C:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/p7_features.py) (`send_fcm_push_if_configured`, routes `/api/notifications/push-token` et `/preferences`)

## 1. Constats positifs
- **Zéro secret côté Flutter :** aucune clé de compte de service Firebase ni jeton OAuth2 privé n'est présent dans `mobile_app_flutter/`.
- **Préférences utilisateur respectées :** `send_fcm_push_if_configured` vérifie `users.notifications_enabled` avant tout envoi.
- **Nettoyage des jetons expirés/invalides (`400`/`404`) :** suppression automatique dans `push_tokens` lorsque FCM signale un jeton inconnu/expiré.
- **Confidentialité écran verrouillé :** les messages Push envoyés pour le chat et les demandes ne contiennent pas le texte privé du message ni de données sensibles.

## 2. Anomalies et limitations critiques
| Gravité | Fichier / Composant | Cause | Preuve | Correction recommandée |
|---|---|---|---|---|
| **Élevée** | `p7_features.py` (`send_fcm_push_if_configured`) | Utilise un jeton statique `FCM_ACCESS_TOKEN` issu des variables d'environnement. Or les jetons OAuth2 Google expirent au bout de **3600 secondes (1 h)**, provoquant des erreurs `401` ensuite. | `backend_api/p7_features.py` lignes 214–215. | Ajouter `google-auth` dans `requirements.txt` et charger `FCM_SERVICE_ACCOUNT_JSON` via `service_account.Credentials.from_service_account_info(..., scopes=["https://www.googleapis.com/auth/firebase.messaging"])` avec rafraîchissement automatique (`creds.refresh(Request())`). |
| **Moyenne** | `p7_features.py` (`send_fcm_push_if_configured`) | Les réponses `401` et `403` de FCM ne déclenchent ni log d'alerte structuré ni tentative de rafraîchissement OAuth2. | `backend_api/p7_features.py` lignes 247–252. | Journaliser explicitement `401`/`403` (sans exposer le jeton) et déclencher un refresh OAuth2 sur `401`. |
| **Moyenne (Externe)** | `mobile_app_flutter/` (Android) | `firebase_core`, `firebase_messaging`, `flutter_local_notifications` et `google-services.json` ne sont pas encore intégrés dans le projet Flutter pour obtenir le vrai token FCM et réveiller l'app fermée. | Inspection de `mobile_app_flutter/pubspec.yaml`. | Créer le projet Firebase, ajouter `google-services.json` dans `android/app/`, intégrer `firebase_messaging` et tester en conditions réelles sur le Redmi 13C. |

**Conclusion LOT 4 :** Le socle d'enregistrement des tokens et de préférences est opérationnel, mais **l'envoi FCM en production n'est pas durable** tant que `FCM_ACCESS_TOKEN` statique n'est pas remplacé par un compte de service OAuth2 auto-renouvelé et que le SDK FCM Android n'est pas câblé.
