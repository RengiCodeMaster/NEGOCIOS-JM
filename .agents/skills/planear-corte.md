---
name: planear-corte
description: Define la spec y el plan del siguiente corte pendiente para aprobación humana.
---

# Planear un corte

1. Antes de planear, completa la lectura indicada en [Reglas permanentes](../../AGENTS.md#reglas-permanentes) y consulta `docs/specs/index.md`.
2. Si `docs/ARCHITECTURE.md` falta o aún conserva campos de plantilla sin resolver, presenta una propuesta de arquitectura basada en el producto. Detente y espera aprobación humana antes de documentarla como definitiva o planear el corte.
3. Toma el primer corte con estado `pendiente` del índice. Comprueba sus dependencias. Si alguna impide planearlo o el índice no tiene cortes pendientes, informa el bloqueo.
4. Lee el código relevante para entender el punto de partida. Crea `docs/specs/XX-nombre.md` a partir de `docs/templates/spec.md` con el ID y el nombre del índice. Define el comportamiento observable, sus límites y los criterios verificables.
5. Crea `docs/plans/XX-nombre.md` a partir de `docs/templates/plan.md`. Divide el corte en tareas independientes vinculadas a sus criterios e indica archivos estimados y comandos de verificación.
6. Presenta la spec y el plan. Detente y espera aprobación humana explícita antes de tocar `src/`, incluso si la arquitectura ya fue aprobada.
