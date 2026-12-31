# Revisión de seguridad — Wallet UNSAAC RC 2

Revisión académica con OWASP MASVS como referencia. No es una certificación ni
un pentest.

## 1. Alcance y modelo de amenazas

- **Activos:** datos financieros, credenciales de acceso, configuración de
  Firebase y almacén de claves de firma.
- **Actores:** usuario autenticado, usuario anónimo y cliente modificado.
- **Fuera de alcance:** seguridad física del dispositivo, ingeniería inversa
  avanzada e infraestructura de Google.

## 2. Autenticación y sesión

| Control | Evidencia | Resultado |
|---|---|---|
| Inicio con correo y contraseña | `auth_bloc_test.dart`, PR21, PR22 | Cumple con dobles |
| Restauración de sesión | `hito2_auth_router_test.dart`, PR5 | Cumple con dobles; la sesión demo no persiste |
| Cierre de sesión | PR5 | Cumple; si falla, la sesión sigue viva |
| Rutas privadas bloqueadas | `hito2_auth_router_test.dart`, PR5 | Cumple |
| Errores sin detalles internos | `AuthErrorMapper`, PR4, PR9 | Cumple |

## 3. Reglas de Cloud Firestore

```text
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid}/transactions/{txId} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }
  }
}
```

| Caso | Resultado esperado | Evidencia |
|---|---|---|
| Leer la colección propia | Permitido | Repositorio con `fake_cloud_firestore` |
| Leer la colección ajena | Denegado | El repositorio separa rutas por `uid`; regla revisada como texto (PR6) |
| Borrar datos ajenos | Denegado | PR20 en el repositorio; regla revisada como texto |
| Cliente sin sesión | Denegado | PR8 en el repositorio; regla revisada como texto |

**Limitación:** las reglas no se ejecutaron en el emulador ni en un proyecto
real. Tampoco validan los campos de cada documento.

## 4. Secretos y configuración

| Archivo | ¿Versionado? | Justificación |
|---|---|---|
| `lib/firebase_options.dart` | Sí | Solo marcadores. Las claves públicas de Firebase identifican el proyecto; no autorizan |
| `android/app/google-services.json` | No | Excluido en `.gitignore` |
| `android/key.properties` | No | Contiene las claves de firma |
| `*.jks` / `*.keystore` | No | Almacén privado, fuera del repositorio |
| `android/key.properties.example` | Sí | Plantilla sin valores reales |

La cuenta demo (`AppConfig`) es pública y solo existe en memoria. La pantalla de
acceso la oculta con `USE_FIREBASE=true`.

```bash
git ls-files | grep -E 'key\.properties$|\.jks|google-services|serviceAccount' || true
bash tool/verificar_entrega.sh --skip-tests
```

## 5. OWASP MASVS

| Control | Evidencia / decisión |
|---|---|
| MASVS-AUTH-1 | Firebase Auth o demo; guardián de rutas; mensaje único ante credenciales incorrectas |
| MASVS-STORAGE-1 | La app no guarda contraseñas. La copia local de Firestore no se borra al cerrar sesión: riesgo aceptado |
| MASVS-STORAGE-2 | `android:allowBackup="false"`; sin `print` ni `debugPrint` en `lib/` |
| MASVS-NETWORK-1 | Open-Meteo por HTTPS |
| MASVS-PLATFORM-1 | Solo se exporta `MainActivity`, necesaria para el lanzador |
| MASVS-CODE-3 | Dependencias directas con versión fija, salvo `cupertino_icons` y `flutter_lints`. No se revisaron vulnerabilidades publicadas |
| MASVS-CODE-4 | Validación en formularios; errores de JSON controlados |
| MASVS-RESILIENCE-2 | Firma release desde `key.properties`; sin ofuscación |
| MASVS-PRIVACY-1 | A Open-Meteo solo se envían las coordenadas fijas de Cusco |

## 6. Hallazgos

| N.º | Hallazgo | Riesgo | Acción | Estado |
|---|---|---|---|---|
| 1 | Reglas abiertas con `if true` | Alto | Regla por `uid` | Corregido |
| 2 | Release firmado siempre con la clave debug | Alto | Firma condicional | Corregido en configuración |
| 3 | Credenciales demo visibles con Firebase | Medio | Se ocultan | Corregido |
| 4 | Copias de seguridad permitidas por defecto | Medio | `allowBackup="false"` | Corregido |
| 5 | Reglas sin prueba en emulador | Medio | Prueba estática y documentación | Aceptado |
| 6 | Copia local de Firestore tras cerrar sesión | Bajo | Documentación | Aceptado |

## 7. Conclusión

- **Riesgo residual:** bajo en modo demo. En modo Firebase no debe publicarse sin
  probar antes las reglas en el emulador con dos usuarios.
- **Responsable de la revisión:** la estudiante, con asistencia de IA.
