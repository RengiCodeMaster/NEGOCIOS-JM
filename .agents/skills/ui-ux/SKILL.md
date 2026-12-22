---
name: ui-ux
description: Úsala al crear o modificar interfaces. Define la pantalla maestra una vez y aplica el diseño aprobado en cada corte.
---

# UI/UX

Consulta [docs/DESIGN.md](../../../docs/DESIGN.md). Si hay una pantalla maestra aprobada, pasa directamente al modo 2.

## Modo 1 — Arranque único

1. Identifica la tarea principal del usuario y elige una sola pantalla que represente el flujo, la densidad de información y los controles habituales.
2. Revisa las referencias y los componentes disponibles. Completa la ficha de diseño en `docs/DESIGN.md` y deja la aprobación pendiente.
3. Prepara solo esa pantalla maestra con contenido representativo. Da prioridad a la acción principal y usa una jerarquía clara de títulos, texto y controles. Documenta dónde se definen los tokens y componentes reutilizables.
4. Aplica la revisión visual de abajo. Presenta la misma pantalla en móvil y escritorio y solicita aprobación humana explícita. Si hay ajustes, itera sobre esa pantalla.
5. Espera la aprobación antes de extender el diseño. Registra la referencia aprobada, quién la aprobó y la fecha en la ficha.

## Modo 2 — Cortes normales

1. Consulta solo la parte de la ficha y los componentes que afectan al corte.
2. Está prohibido cambiar el diseño aprobado o editar `docs/DESIGN.md`. Compón la interfaz únicamente con tokens, componentes y variantes existentes. Conserva sus estilos, estados y comportamiento responsive.
3. Si falta una pieza imprescindible, indica qué necesidad queda sin cubrir y pide una decisión de diseño por separado. Detén solo la parte afectada.
4. Aplica la revisión visual. Corrige las desviaciones con los recursos aprobados y repite solo las comprobaciones afectadas.

## Revisión visual

- Usa el navegador integrado y reutiliza la sesión durante la implementación. Compara la zona afectada con la pantalla maestra de [DESIGN.md](../../../docs/DESIGN.md) cuando esté aprobada. Para pantallas nuevas o cambios de distribución revisa móvil y escritorio.
- Consulta solo los errores de consola y red del flujo. Comprueba recortes, solapamientos y desplazamiento horizontal accidental con textos largos y los estados de carga, vacío y error aplicables.
- Comprueba contraste y legibilidad, etiquetas accesibles, navegación por teclado, foco visible y controles cómodos al tacto. Respeta la preferencia de movimiento reducido cuando haya animación.
- Resume el resultado e indica vistas pendientes. Captura solo lo necesario para aprobar la pantalla o demostrar un fallo. Evita repetir capturas completas.
