# 04 — VARIANTES DE BUILD ANDROID (`localHttp` vs `secureHttps`)

**Fichier :** `mobile_app_flutter/android/app/build.gradle.kts`

---

## 1. Déclaration des Product Flavors

```kotlin
flavorDimensions += "network"
productFlavors {
    create("localHttp") {
        dimension = "network"
        applicationIdSuffix = ".localhttp"
    }
    create("secureHttps") {
        dimension = "network"
    }
}
```

---

## 2. Comparaison des configurations Android

| Élément | Flavor `localHttp` | Flavor `secureHttps` (`main`) |
|---|---|---|
| `applicationId` | `com.example.signalement_urbain.localhttp` | `com.example.signalement_urbain` |
| `AndroidManifest.xml` | `src/localHttp/AndroidManifest.xml` (`usesCleartextTraffic="true"` via `tools:replace`) | `src/main/AndroidManifest.xml` (`usesCleartextTraffic="false"`) |
| `network_security_config.xml` | `src/localHttp/res/xml/network_security_config.xml` : HTTP autorisé **uniquement** pour `192.168.1.235`, `10.0.2.2`, `127.0.0.1`, `localhost` ; `base-config cleartextTrafficPermitted="false"` | `src/main/res/xml/network_security_config.xml` : `base-config cleartextTrafficPermitted="false"` + `@raw/local_ca` |
| Coexistence sur téléphone | Peut être installé en parallèle de `secureHttps` grâce à `.localhttp` | Identifiant de production standard |
