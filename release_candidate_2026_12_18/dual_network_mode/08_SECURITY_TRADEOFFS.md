# 08 — ARBITRAGES DE SÉCURITÉ (`LOCAL_HTTP` vs `SECURE_HTTPS`)

---

## 1. Risques du mode `LOCAL_HTTP`

- **Absence de chiffrement en transit :** les identifiants (`/auth/login`), le JWT (`Authorization: Bearer ...`) et les photos transitent en clair sur le réseau Wi-Fi local.
- **Vulnérabilité aux interceptions locales :** sur un Wi-Fi public ou partagé non maîtrisé, un attaquant sur le même sous-réseau peut sniffer ou altérer les requêtes HTTP.

---

## 2. Conditions d'utilisation acceptables pour `LOCAL_HTTP`

- Réseau local privé ou point d'accès contrôlé exclusivement pour les **Travaux Pratiques / soutenance / développement**.
- Restriction stricte dans `android/app/src/localHttp/res/xml/network_security_config.xml` aux seuls hôtes locaux (`192.168.1.235`, `10.0.2.2`, `127.0.0.1`, `localhost`) ; tout autre domaine reste bloqué en HTTP par `<base-config cleartextTrafficPermitted="false">`.
- Séparation par *product flavor* Android (`localHttp` avec `.localhttp` vs `secureHttps`), garantissant qu'un build `secureHttps` n'autorise **jamais** le trafic HTTP en clair.

---

## 3. Recommandation pour tout déploiement réel

- Basculer sur `APP_NETWORK_MODE=secure_https` (défaut) et la variante Android `secureHttps`, idéalement derrière un reverse proxy Nginx + certificat TLS public (Let's Encrypt) avec nom de domaine.
