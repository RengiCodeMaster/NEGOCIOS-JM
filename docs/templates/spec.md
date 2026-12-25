# Spec del corte [ID] — [Nombre]

Define el comportamiento observable, los límites y cómo verificarlos. Revisa el código existente antes de fijar nombres internos de funciones o decisiones de implementación.

## Objetivo

[Quién necesita el cambio y qué resultado debe poder obtener.]

## Alcance incluido

- [Capacidad o comportamiento que entrega este corte.]

## Fuera de alcance

- [Capacidad o comportamiento que queda fuera de este corte.]

## Datos y entidades

| Entidad o dato | Operación esperada | Restricción |
| --- | --- | --- |
| [Entidad o dato] | [Lectura, creación, cambio o eliminación] | [Campos, validación o aislamiento relevantes] |

## Flujos o endpoints esperados

| Flujo o método y ruta | Actor y entrada | Resultado observable |
| --- | --- | --- |
| [Flujo o endpoint] | [Rol, estado inicial y acción o solicitud] | [Respuesta y efecto observable, incluido el error si aplica] |

## Reglas de seguridad del corte

- [Actor, acción y datos permitidos. Indica el resultado esperado cuando falte permiso.]

## Criterios de aceptación

- [ ] **CA-01** — Dado [estado inicial], al [acción], se observa [resultado verificable].
