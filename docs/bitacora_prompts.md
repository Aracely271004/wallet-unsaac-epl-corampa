# Bitácora de prompts — Wallet UNSAAC RC 2

Herramienta: Claude (Opus 5.6). La IA escribió los cambios sin poder ejecutar
Flutter. La estudiante integró cada entrega, ejecutó las pruebas en su equipo y
decidió qué aceptar.

| ID | Fecha | Hito | Prompt (resumen) | Respuesta (síntesis) | Decisión | Verificación |
|---|---|---|---|---|---|---|
| P0 | 29/12/2026 | Exploración | Mapa del repositorio, TODO, riesgos y preguntas | Mapa, 32 TODO y riesgos R1–R5 | Aceptado tras contrastarlo con `git grep` | Base 30/30; aceptación +5 −41 |
| P1 | 29/12/2026 | Plan | Plan de cinco hitos y pruebas propias | Secuencia, pruebas PR1–PR13 y rollback | Aceptado con ocho decisiones propias | Revisión contra la rúbrica |
| P2 | 29/12/2026 | H1 | Edición, errores y una sola escucha | Transformer propio y errores centralizados | Aceptado, `fba29b0` | Hito 1: 6/6; base 34/34 |
| P3 | 29/12/2026 | H2 | Sesión, errores y rutas | `emit.forEach`, mapper y guardián | Aceptado, `65fe596`, con la captura de `Error` añadida | Hito 2: 12/12; base 38/38 |
| P4 | 30/12/2026 | H3 | Repositorio Firestore y reglas | CRUD por `uid` y regla estricta | Aceptado, `56dd39c`, con limitaciones del doble | Hito 3: 10/10; base 43/43 |
| P5 | 30/12/2026 | H4a | Errores HTTP y reintento | Cinco tipos de fallo y reintento | Aceptado, `419efb8` | 7/7; base 47/47; teléfono con y sin red |
| P6 | 30/12/2026 | H4b | Cálculo del panel y gráficas | Filtros por día, categorías y serie mensual | Aceptado, `054818f` | Aceptación 46/46; cobertura 74.8 % |
| P7 | 30/12/2026 | H5a | Pruebas, rendimiento y seguridad | 12 pruebas y `buildWhen` | **Corregido:** dos pruebas se bloqueaban | 105 pasan, 2 fallan; cobertura 87.3 % |
| P7-R1 | 30/12/2026 | Corrección | Causa raíz del bloqueo de PR12 y PR15 | Lectura del stream dentro del reloj simulado | Ver nota | PENDIENTE: registrar la salida |
| P8 | 30/12/2026 | H5b | Release y documentación, junto con P7-R1 | Firma condicional, INTERNET, PR13 y documentos | Pendiente de revisión | PENDIENTE: registrar la salida |

## Iteración P7-R1

- **Fallo detectado:** PR12 y PR15 agotaron 10 minutos cada una. El script de
  entrega reprodujo el mismo fallo.
- **Hipótesis de la estudiante:** la prueba espera en tiempo real algo que el
  reloj simulado no hace avanzar. La idea general era correcta; la latencia y
  `pumpAndSettle` se descartaron, porque la latencia es cero y el ayudante usa
  esperas acotadas.
- **Diagnóstico:** solo se bloquean las dos pruebas que esperan
  `watchSummary().first`. `first` espera la cancelación de la suscripción, y esa
  espera termina fuera del reloj simulado.
- **Reparación:** leer el valor con `listen` y `tester.pump()`, sin esperar la
  cancelación. No cambian las comprobaciones ni la app.
- **Protección:** límite de 60 segundos por prueba en ese archivo.
- **Aprendizaje:** una prueba escrita y no ejecutada no es evidencia.
