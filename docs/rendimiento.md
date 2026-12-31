# Informe breve de rendimiento — Wallet UNSAAC RC 2

## 1. Entorno de medición

| Elemento | Valor |
|---|---|
| Dispositivo | TECNO KJ5 (720 × 1612 px, 360 dp de ancho) |
| Flutter / Dart | 3.47.5 / 3.13.4 |
| Modo | **Debug** |
| Fecha | 30/12/2026 |

Los tiempos en debug no representan los de una versión release. Las capturas
sirven para contar reconstrucciones, no para concluir sobre fluidez.

## 2. Escenarios observados

| Escenario | Observación en DevTools |
|---|---|
| Arranque y login | Varios cuadros lentos; `MaterialApp` se construye 3 veces |
| Panel y filtros | Cuadros lentos aislados; el promedio general mostró entre 39 y 48 FPS |

## 3. Hallazgos y decisiones

| N.º | Hallazgo | Evidencia | Decisión |
|---|---|---|---|
| 1 | Cada estado de sesión reconstruía toda la app | `app.dart:87` y `:108` pasan de 1 a 3 construcciones en el login; la sesión cambia una vez | Corregido con `buildWhen` (commit `d4d29c0`) |
| 2 | Cálculo del panel dentro de `build` | Las capturas no muestran las filas del panel | Sin cambio: no hay evidencia de costo. La calculadora recorre la lista una sola vez |
| 3 | Cuadros lentos | Capturas en debug | No concluyente: falta medir en modo profile |

**Antes / después del hallazgo 1:** antes, 3 construcciones medidas. Después, 2
esperadas; **no se volvió a medir en DevTools**. PR14 comprueba que `AuthLoading`
no reconstruye `MaterialApp`.

## 4. Conclusión

- **Mejora comprobada:** se elimina una reconstrucción completa por login.
- **Cuello de botella:** no identificado con esta evidencia.
- **Limitación:** no hay mediciones en modo profile ni release.
