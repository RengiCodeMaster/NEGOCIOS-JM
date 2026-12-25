---
name: ui-ux
description: Úsala al crear o modificar interfaces. Define la pantalla maestra una vez y aplica el diseño aprobado en cada corte.
---

# UI/UX

Comprueba en el chat la aprobación vigente del usuario de [docs/DESIGN.md](../../../docs/DESIGN.md) y de ambas vistas de la pantalla maestra antes del modo 2. Una ficha rellenada no basta.

## Modo 1 — Arranque único

1. Identifica la tarea principal del usuario y elige una sola pantalla que represente el flujo, la densidad de información y los controles habituales.
2. Respeta las plantillas, marca, referencias y componentes del usuario. Propón en el chat la ficha completa de DESIGN.md con tipografía, paleta, espaciado, densidad y composición concretos. Si hay referencias contradictorias, pregunta.
3. Prepara solo una vista previa aislada de la pantalla maestra, sin modificar la app. Usa datos representativos del dominio, textos específicos y una acción principal clara. Justifica la jerarquía por la tarea. Evita por defecto héroes de marketing en herramientas, mosaicos de tarjetas iguales, degradados decorativos, brillos, insignias, iconos y métricas de relleno. Respeta siempre la referencia acordada.
4. Aplica la revisión visual de abajo. Presenta en el chat la ficha completa de DESIGN.md junto con la pantalla en móvil y escritorio. Pide un único sí al conjunto y termina el turno. Si hay ajustes, vuelve a presentar la revisión.
5. Solo tras el sí escribe la ficha con la referencia, versión, autor de la aprobación y fecha. Integra la pantalla durante la ejecución del corte correspondiente.

## Modo 2 — Cortes normales

1. Consulta solo la parte de la ficha y los componentes que afectan al corte.
2. Está prohibido cambiar el diseño aprobado o editar `docs/DESIGN.md`. Compón la interfaz únicamente con tokens, componentes y variantes existentes. Conserva sus estilos, estados y comportamiento responsive.
3. Si falta una pieza imprescindible, detente y presenta el cambio de diseño para nueva aprobación.
4. Agrupa los ajustes de una misma pantalla o flujo en una revisión visual durante la implementación. Revisa antes si hay dudas o riesgo de regresión. Corrige las desviaciones con los recursos aprobados y repite solo las comprobaciones afectadas. Conserva la revisión independiente del QA.

## Revisión visual

- Contrasta las vistas con la plantilla del usuario y la ficha aprobada. Revisa composición, tipografía, color, espacios, componentes y contenido. Documenta las diferencias. Una desviación sin aprobar impide dar el QA por válido.

- Usa el navegador integrado y reutiliza la sesión durante la implementación. Compara la zona afectada con la pantalla maestra de [DESIGN.md](../../../docs/DESIGN.md) cuando esté aprobada. Para pantallas nuevas o cambios de distribución revisa móvil y escritorio.
- Consulta solo los errores de consola y red del flujo. Comprueba recortes, solapamientos y desplazamiento horizontal accidental con textos largos y los estados de carga, vacío y error aplicables.
- Comprueba contraste y legibilidad, etiquetas accesibles, navegación por teclado, foco visible y controles cómodos al tacto. Respeta la preferencia de movimiento reducido cuando haya animación.
- Resume el resultado e indica vistas pendientes. Captura solo lo necesario para aprobar la pantalla o demostrar un fallo. Evita repetir capturas completas.
