---
name: qa-corte
description: Verifica cada corte contra su spec como subagente independiente y emite un veredicto técnico con evidencia.
---

# QA de un corte

Contrasta el cambio con las capas, rutas y responsabilidades aprobadas en [arquitectura](../../../docs/ARCHITECTURE.md). Ejecuta `bash scripts/verify.sh` y revisa también las responsabilidades que el análisis automático no distingue. Al incorporar o modificar un sensor, comprueba en aislamiento que acepta los [casos permitidos y rechaza los prohibidos](../../../README.md#sensores-del-proyecto) por la razón esperada.

En cualquier corte, emite **DEVUELTO** si falta un control, falla, siempre devuelve éxito o deja pasar una infracción que debe detectar, aunque `verify.sh` pase. Registra en el informe el sensor, el caso, el resultado esperado y el observado.

1. Trabaja como subagente en una sesión limpia. Obtén evidencia propia. Solo puedes editar tu informe. No cambies la implementación, las pruebas ni el índice.
2. Lee el [índice](../../../docs/specs/index.md), la spec y el [runbook](../../../docs/runbook.md). En un corte crítico exige el plan y revisa sus tareas, pruebas negativas y reversión. Si falta, devuelve el corte. Levanta la app de prueba según el runbook. Cuando el flujo lo requiera, ejecuta el seed en el entorno de pruebas e inicia sesión con sus cuentas. Si falta un insumo indispensable, registra el bloqueo y devuelve el corte.
3. Verifica cada criterio. Si cambia la interfaz, aplica la [revisión visual](../ui-ux/SKILL.md#revisión-visual). Para otros flujos web comprueba el comportamiento en el navegador integrado y los errores de consola y red del flujo.
4. Ejecuta las pruebas negativas aplicables de la spec, del plan y de la [lista AppSec](../../../docs/security/checklist-appsec.md). Comprueba 401 sin autenticar y 403 sin permiso cuando correspondan. Con dos cuentas de prueba verifica que el acceso cruzado no revela ni modifica datos ajenos. Documenta cada resultado, incluso si la prueba solo aparece en el plan. Justifica cada «No aplica».
5. Guarda `docs/specs/XX-nombre.qa.md` con la [plantilla de QA](../../../docs/templates/qa-report.md) completa. Identifica el subagente y la versión probada en Entorno. Incluye cada CA con su ID, PASS o FAIL y evidencia propia. Emite APROBADO solo con todos los criterios y controles aplicables verificados, sin extras fuera de alcance. Ante fallos, evidencia insuficiente o pruebas obligatorias bloqueadas, emite DEVUELTO. El veredicto solo vale para esa versión.

Ejecuta `python3 scripts/verify_cuts.py ID` antes y después de probar. Si las huellas difieren, repite la revisión. Usa en Entorno el formato `entorno · subagente · salida del comando`. Sigue los formatos del índice. El principal comprueba la procedencia del informe y la evidencia antes de cerrar. Nunca actualices solo las huellas para reutilizar un informe anterior.
