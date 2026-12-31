# Checklist de publicación — Wallet UNSAAC RC 2

`[x]` indica una verificación hecha. **PENDIENTE** indica un paso que falta
ejecutar en el equipo de la estudiante. La app no se publica en Google Play.

## 1. Versión y configuración

- [x] `pubspec.yaml` declara `version: 2.0.0+2`.
- [x] `applicationId` es `pe.edu.unsaac.wallet_unsaac`.
- [x] `minSdk`, `targetSdk` y `compileSdk` usan los valores de Flutter 3.47.5.
- [x] `INTERNET` está en el manifiesto principal (PR13).
- [x] La app funciona en un TECNO KJ5 con `flutter run`.
- [ ] La app compila con `flutter build appbundle --release`. PENDIENTE

## 2. Firma y AAB

- [x] `android/key.properties.example` documenta las variables.
- [x] `build.gradle.kts` usa la firma release cuando existe `key.properties`.
- [x] `.gitignore` excluye claves, almacenes, `google-services.json` y `.env`.
- [ ] AAB firmado con la clave propia, comprobado con `keytool`. PENDIENTE

## 3. Firebase y seguridad

- [x] Reglas sin `if true` ni comodines (PR6 y script).
- [ ] Reglas probadas en emulador con dos usuarios. **No realizado:** limitación.
- [x] Sin claves privadas ni `google-services.json` en el repositorio.
- [x] El cierre de sesión redirige al login (PR5).

## 4. Contenido de tienda

No aplica: no se publica en Google Play.

## 5. Evidencias

| Evidencia | Resultado | Estado |
|---|---|---|
| Aceptación (`054818f`) | 46 de 46 | Verificado |
| Suite completa (`961ef24`) | 105 pasan, 2 bloqueadas | Reparado en P7-R1 |
| Suite completa (final) | Esperado: 110 | PENDIENTE |
| Cobertura (`961ef24`) | 1296 de 1485 líneas, 87.3 % | Verificado |
| `flutter analyze` (`961ef24`) | Sin observaciones | Verificado |
| `verificar_entrega.sh` (final) | Esperado: 0 fallos | PENDIENTE |
| AAB firmado | — | PENDIENTE |

## 6. Cierre

- [x] README y documentos actualizados con limitaciones.
- [ ] Tag `v2.0.0-rc2` publicado. PENDIENTE
- [ ] Informe entregado. PENDIENTE
