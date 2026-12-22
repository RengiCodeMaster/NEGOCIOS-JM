---
name: planear-corte
description: Prepara una spec breve para un corte estándar y añade un plan para cambios críticos. Úsala al definir el siguiente corte o cuando se solicite planificarlo.
---

# Planear un corte

1. Toma el corte solicitado o el primer pendiente del [índice](../../../docs/specs/index.md). Comprueba sus dependencias e indica cualquier bloqueo.
2. Revisa el código afectado. Si falta una decisión de arquitectura imprescindible, propón una solución y espera aprobación antes de fijarla.
3. Crea o actualiza `docs/specs/XX-nombre.md` desde la [plantilla](../../../docs/templates/spec.md) y enlázala en el índice.
4. Si el [flujo](../../../AGENTS.md#cómo-elegir-el-flujo) exige un plan, usa la [plantilla](../../../docs/templates/plan.md) en `docs/plans/XX-nombre.md`. Vincula las pruebas negativas a sus criterios, documenta la reversión y presenta ambos documentos para aprobación.
