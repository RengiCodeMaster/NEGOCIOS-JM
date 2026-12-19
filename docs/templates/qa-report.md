# QA del corte [ID] — [Nombre]

- **Spec** — [Enlace a la spec evaluada.]
- **Entorno** — [Versión o commit y entorno de prueba.]

## Criterios de aceptación

| Criterio | Resultado | Evidencia observada |
| --- | --- | --- |
| [ID del criterio] | [PASS o FAIL] | [Prueba ejecutada y resultado observado] |

## Pruebas en navegador

| Flujo probado | Resultado | Errores de consola | Errores de red |
| --- | --- | --- | --- |
| [Flujo y ruta] | [PASS o FAIL] | [Errores observados o ninguno] | [Solicitud, estado y error observados o ninguno] |

## Pruebas negativas de permisos

Indica qué comprobaciones quedaron bloqueadas o fuera de alcance y por qué.

| Caso | Resultado esperado | Resultado observado | PASS / FAIL |
| --- | --- | --- | --- |
| Solicitud sin autenticar | 401 | [Estado y evidencia] | [PASS o FAIL] |
| Cuenta autenticada sin permiso | 403 | [Estado y evidencia] | [PASS o FAIL] |
| Acceso a datos ajenos | Acceso denegado según la spec, sin revelar ni modificar datos | [Estado y evidencia] | [PASS o FAIL] |

## Bloqueos y comprobaciones que no aplican

- [Criterio o prueba, motivo y efecto sobre el veredicto.]

## Hallazgos

- **[Título y criterio afectado]**
  1. [Precondición y datos de prueba.]
  2. [Acción exacta para reproducir.]
  - **Esperado** — [Resultado según la spec.]
  - **Observado** — [Resultado y evidencia.]

## Veredicto

**[APROBADO / DEVUELTO]** — [Motivo breve.]
