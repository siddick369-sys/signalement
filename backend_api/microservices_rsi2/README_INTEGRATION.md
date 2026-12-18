# Intégration des 12 Microservices RSI 2 dans le Backend Principal

## Comment intégrer les Blueprints Flask

Dans `main_server.py`, ajoutez après la définition de `app` :

```python
from microservices_rsi2.01_Maryam.access_control import bp as bp_maryam
from microservices_rsi2.02_Siddick.login_form_receiver import bp as bp_siddick
from microservices_rsi2.03_Edena.client_validator import bp as bp_edena
from microservices_rsi2.04_Ayouba.auth_verifier import bp as bp_ayouba
from microservices_rsi2.05_Faiza.token_issuer import bp as bp_faiza
from microservices_rsi2.06_Julien.token_ttl import bp as bp_julien
from microservices_rsi2.07_Nguetche.token_session import bp as bp_nguetche
from microservices_rsi2.08_Kratos.auth_header_injector import bp as bp_kratos
from microservices_rsi2.09_Moubeke.protected_request_sender import bp as bp_moubeke
from microservices_rsi2.10_Sakinatou.auth_middleware import bp as bp_sakinatou
from microservices_rsi2.11_Ita.logout_service import bp as bp_ita
from microservices_rsi2.12_Tres_Simple.post_logout_blocker import bp as bp_tres_simple

app.register_blueprint(bp_maryam)
app.register_blueprint(bp_siddick)
app.register_blueprint(bp_edena)
app.register_blueprint(bp_ayouba)
app.register_blueprint(bp_faiza)
app.register_blueprint(bp_julien)
app.register_blueprint(bp_nguetche)
app.register_blueprint(bp_kratos)
app.register_blueprint(bp_moubeke)
app.register_blueprint(bp_sakinatou)
app.register_blueprint(bp_ita)
app.register_blueprint(bp_tres_simple)
```

## URLs disponibles après intégration

| Membre | Préfixe | Endpoints clés |
|--------|---------|----------------|
| Maryam | `/maryam` | `/check-access?action=read|create` |
| Siddick | `/siddick` | `/preview-login`, `/receive-form` |
| Edena | `/edena` | `/validate` |
| Ayouba | `/ayouba` | `/verify-credentials` |
| Faiza | `/faiza` | `/generate-token`, `/inspect-token` |
| Julien | `/julien` | `/token-info` |
| Nguetche | `/nguetche` | `/store-session`, `/session-status` |
| Kratos | `/kratos` | `/build-header`, `/simulate-without-token` |
| Moubeke | `/moubeke` | `/preview-request` |
| Sakinatou | `/sakinatou` | `/check-request`, `/demo-without-token` |
| Ita | `/ita` | `/logout`, `/revoked-list` |
| Tres_Simple | `/tres-simple` | `/test-after-logout`, `/summary` |
