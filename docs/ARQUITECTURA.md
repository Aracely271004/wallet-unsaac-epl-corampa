# Arquitectura de Wallet UNSAAC (RC 2)

Documento de apoyo para leer el repositorio antes de pedir cambios a la IA.
Describe la organización actual y los puntos de extensión de la EPL-UII.

## 1. Regla de dependencia

```text
┌──────────────────────┐        ┌──────────────────────┐
│     presentation     │        │        data          │
│  páginas, widgets,   │        │  Firestore, HTTP,    │
│  blocs               │        │  memoria, mappers    │
└──────────┬───────────┘        └──────────┬───────────┘
           │                               │
           ▼                               ▼
┌──────────────────────────────────────────────────────┐
│                       domain                         │
│  entidades, contratos de repositorio, errores,       │
│  cálculos puros (WalletSummary, DashboardCalculator) │
└──────────────────────────────────────────────────────┘
```

- `presentation` importa `domain`, nunca `data` ni SDK de Firebase/HTTP.
  **Excepción documentada:** `auth_bloc.dart` importa `AuthErrorMapper` desde
  `data/`, porque la prueba de aceptación del Hito 2 fija esa ubicación.
- `data` implementa interfaces de `domain`; el mapeo de tipos externos queda
  confinado aquí (`MovementMapper`, `AuthErrorMapper`).
- `domain` no importa Flutter. `DashboardCalculator` es estático y puro; se
  prueba sin widgets.
- `core` puede ser importado por todas las capas; no contiene reglas de
  negocio de una funcionalidad.
- `app.dart` es la raíz de composición: provee repositorios y blocs. Ninguna
  pantalla construye un repositorio concreto.

## 2. Composición y ciclo de vida

```text
main()
  └─ AppDependencies.bootstrap()
       ├─ demo: DemoAuthRepository + InMemoryWalletRepository + clima
       └─ firebase: FirebaseAuthRepository + FirestoreWalletRepository
  └─ WalletApp(dependencies)
       ├─ AuthBloc (raíz, escucha AuthStarted)
       ├─ ThemeCubit (raíz)
       ├─ GoRouter (refreshListenable = AuthBloc.stream)
       └─ por sesión: MovementsBloc + WeatherBloc
```

- `AuthBloc` y `ThemeCubit` viven toda la aplicación.
- `MovementsBloc` y `WeatherBloc` se recrean cuando cambia el `uid`
  autenticado. Así se evita reutilizar el stream del usuario anterior.
- `WalletRepository` se construye con un `uidProvider` que lee la sesión; la
  ruta de Firestore se deriva del usuario, no de un parámetro de la UI.

## 3. Flujos principales

### 3.1 Autenticación y rutas

```text
AuthPage ──AuthSignInRequested──► AuthBloc ──► AuthRepository
                                      │
                                      ├─ AuthLoading
                                      ├─ AuthAuthenticated(user)
                                      └─ AuthFailure(message)

AuthBloc.stream ──► GoRouterRefreshStream ──► GoRouter.redirect
                                                   │
                                          authRedirect(state, location)
                                                   │
                                    /login ↔ /wallet, /dashboard, /profile
```

- Rutas públicas: `/login`, `/register`.
- Rutas privadas: `/wallet`, `/dashboard`, `/profile`, `/movement/new`,
  `/movement/:id`.
- `AuthStarted` restaura la sesión y sigue `authStateChanges` con
  `emit.forEach`; `close()` cancela la escucha.
- El cierre de sesión emite `AuthUnauthenticated`; el guardián redirige.
- `GoRouterRefreshStream` traduce el stream del bloc a `Listenable`.

### 3.2 Billetera y movimientos

```text
UI ──MovementsStarted──► MovementsBloc ──emit.forEach──► WalletRepository
                                                           │
                                      watchSummary() ◄─────┘
                                              │
                                      WalletSummary
                                              │
UI ◄──MovementsReady / MovementsFailure◄──────┘

UI ──MovementAdded / MovementUpdated / MovementRemoved / MovementsCleared──►
MovementsBloc ──► WalletRepository ──► stream ──► MovementsReady
```

- `watchSummary()` emite el estado vigente al suscribirse y cada escritura.
- Las escrituras no devuelven el resumen; el stream es la fuente de verdad.
- Un nuevo `MovementsStarted` cancela la escucha anterior (`_restartable`).
- Todo fallo, sea `Exception` o `Error`, emite `MovementsFailure` y se reporta
  con `addError`.
- El formulario usa `MovementAdded` o `MovementUpdated`; la edición busca el
  movimiento en `MovementsReady`.

### 3.3 Clima

```text
WeatherCard ──WeatherLoadRequested──► WeatherBloc ──► WeatherRepository
                                                          │
                                         HttpWeatherRepository
                                                          │
                                                Open-Meteo /v1/forecast
```

- `HttpWeatherRepository` recibe `http.Client` y `timeout` por constructor.
- Las excepciones de dominio (`WeatherTimeoutException`,
  `WeatherNetworkException`, `WeatherHttpException`, `WeatherFormatException`)
  las traduce el repositorio; el bloc solo muestra `message`.
- `WeatherRetryRequested` repite la consulta.
- `DemoWeatherRepository` permite trabajar sin red.

### 3.4 Panel

```text
MovementsReady ──► DashboardCalculator.calculate(movements, filter)
                           │
                    DashboardData
                    ├─ income / expenses / balance / count
                    ├─ expensesByCategory: List<CategoryTotal>
                    └─ monthlyBalance: List<MonthlyBalance>
                           │
        DashboardPage ──► CategoryChart (PieChart) + MonthlyChart (BarChart)
```

- `DashboardFilter` combina tipo (`income`/`expense`) y rango inclusivo de
  fechas. Un rango invertido produce un panel vacío.
- `expensesByCategory` se ordena por monto descendente y desempata por nombre.
- `monthlyBalance` agrupa `signedAmount` por año-mes y ordena ascendente.
- Las gráficas deben mostrar estado vacío y no desbordar.

## 4. Datos y persistencia

| Entorno | Auth | Billetera | Clima |
|---|---|---|---|
| Demo | `DemoAuthRepository` (memoria) | `InMemoryWalletRepository` | Open-Meteo o demo |
| Firebase | `FirebaseAuthRepository` | `FirestoreWalletRepository` | Open-Meteo o demo |

### Firestore

```text
users/{uid}/transactions/{txId}
  title:    string
  category: string
  amount:   number
  type:     "income" | "expense"
  date:     Timestamp
```

- El id del documento es la fuente de verdad; no se guarda dentro del mapa.
- `watchSummary` ordena por `date` descendente.
- `clearMovements` usa un `WriteBatch`.
- Las reglas exigen `request.auth != null` y
  `request.auth.uid == uid`; no existe un comodín global.
- `MovementMapper` aísla la conversión `Timestamp` ↔ `DateTime`.

## 5. Pruebas

| Conjunto | Archivos | Propósito |
|---|---|---|
| Base y propias | `test/base/` | 30 originales y las propias PR1–PR22. |
| Aceptación | `test/acceptance/` | Especificación ejecutable de H1–H4. |
| Soporte | `test/support/` | Datos deterministas y helpers. |

Herramientas: `flutter_test`, `bloc_test`, `mocktail`, `fake_cloud_firestore`,
`http/testing.dart` (`MockClient`). Las pruebas no requieren Firebase real ni
red: los adaptadores se sustituyen por dobles.

## 6. Puntos de extensión para la evaluación

1. **H1:** `lib/features/wallet/presentation/blocs/movements/movements_bloc.dart`.
2. **H2:** `auth_bloc.dart`, `auth_error_mapper.dart`, `auth_redirect.dart`,
   `app_router.dart`.
3. **H3:** `firestore_wallet_repository.dart`, `firestore.rules`,
   `movement_mapper.dart` (revisar) y pruebas de aislamiento.
4. **H4:** `http_weather_repository.dart`, `weather_bloc.dart`,
   `dashboard_calculator.dart`, `category_chart.dart`, `monthly_chart.dart`,
   `dashboard_page.dart` (integración).
5. **H5:** `android/`, `.gitignore`, `docs/`, `README.md`,
   `tool/verificar_entrega.sh`.

No cambies los contratos públicos sin justificarlo: las pruebas de aceptación y
la rúbrica evalúan la compatibilidad con la arquitectura existente.
