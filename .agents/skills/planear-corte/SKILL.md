---
name: planear-corte
description: Prepara una spec breve para un corte estándar y añade un plan para cambios críticos. Úsala al definir el siguiente corte o cuando se solicite planificarlo.
---

# Planear un corte

1. Sigue las [reglas permanentes](../../../AGENTS.md#reglas-permanentes) y el [flujo elegido](../../../AGENTS.md#cómo-elegir-el-flujo). Para un ajuste rápido basta la comprobación directa.
2. Consulta el [índice](../../../docs/specs/index.md). Toma el corte solicitado o el primer pendiente y comprueba sus dependencias. Si falta el corte o hay un bloqueo, indica qué se necesita.
3. Revisa el código afectado. Si la arquitectura necesaria aún está sin definir, propone una solución basada en el producto y espera aprobación antes de fijarla.
4. Crea o actualiza `docs/specs/XX-nombre.md` desde la [plantilla](../../../docs/templates/spec.md). Enlázala en el índice. Para el flujo estándar, termina aquí la planificación.
5. En el flujo crítico, prepara `docs/plans/XX-nombre.md` con la [plantilla de plan](../../../docs/templates/plan.md). Incluye pruebas negativas y reversión. Presenta spec y plan para aprobación explícita antes de implementar.
