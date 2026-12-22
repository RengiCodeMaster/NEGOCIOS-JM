---
name: qa-corte
description: Verifica un corte contra su spec y emite un veredicto con evidencia. Úsala para QA independiente al cerrar cambios críticos o cuando se solicite.
---

# QA de un corte

1. Trabaja como subagente en una sesión limpia. Obtén evidencia propia del corte y mantén `src/` en modo de solo lectura.
2. Lee la spec y las secciones aplicables del [runbook](../../../docs/runbook.md). Prepara el entorno y los datos de prueba que requiera el flujo.
3. Verifica cada criterio. Si cambia la interfaz, aplica la [revisión visual](../ui-ux/SKILL.md#revisión-visual). Para otros flujos web comprueba el comportamiento en el navegador integrado y los errores de consola y red del flujo.
4. Ejecuta las pruebas negativas aplicables de la spec y de la [lista AppSec](../../../docs/security/checklist-appsec.md) con cuentas y datos de prueba.
5. Guarda `docs/specs/XX-nombre.qa.md` con la [plantilla de QA](../../../docs/templates/qa-report.md). Emite APROBADO si se cumplen todos los criterios y controles aplicables. Ante fallos o pruebas obligatorias bloqueadas, emite DEVUELTO.
