---
name: planear-corte
description: Prepara la spec completa de un corte elegido por el usuario y añade un plan para cambios críticos.
---

# Planear un corte

Lee [producto](../../../docs/PRODUCT.md) y [arquitectura](../../../docs/ARCHITECTURE.md) antes de planear. Si falta un documento, contiene campos de plantilla sin resolver o falta su aprobación en el chat, vuelve a la primera etapa pendiente. Solo si esa etapa es arquitectura, propón también los sensores del stack. Pide aprobación de la etapa pendiente y termina el turno sin completar archivos ni avanzar al corte. Si ambas etapas están completas y aprobadas, continúa sin repetir la consulta.

1. Comprueba las [aprobaciones previas](../../../AGENTS.md#aprobación-humana-obligatoria), el corte solicitado o el siguiente pendiente y sus dependencias en el [índice](../../../docs/specs/index.md). Si falta una decisión, vuelve a esa etapa y espera. Respeta el orden aprobado.
2. Revisa el código y presenta la [spec completa](../../../docs/templates/spec.md) en el chat. Vincula cada requisito a su fuente y a criterios observables con éxito y error. Explicita exclusiones. No inventes campos, rutas, reglas ni tecnologías. Resuelve dudas con el usuario y espera su aprobación antes de guardar `docs/specs/XX-nombre.md`.
3. Para críticos presenta después el [plan](../../../docs/templates/plan.md) con pruebas negativas por criterio y reversión. Espera el sí del usuario al plan en el chat antes de guardar `docs/plans/XX-nombre.md`.
4. En cada solicitud de aprobación termina el turno. Con las dependencias listas, implementa tras el sí a la spec estándar o al plan crítico sin pedir otra confirmación. Si cambia el alcance, presenta la revisión y espera aprobación.
