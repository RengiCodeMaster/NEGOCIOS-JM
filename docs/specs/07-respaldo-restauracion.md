# Spec del corte 07 — Respaldo y restauración local

## Objetivo

El comerciante puede recuperar toda la información del negocio al cambiar de celular, reinstalar la aplicación o perder el dispositivo, siempre que conserve una copia accesible del respaldo.

Corte crítico por el reemplazo de datos. Fuentes del alcance aprobado en el chat — [Producto](../PRODUCT.md#flujos-de-la-versión), [Arquitectura](../ARCHITECTURE.md#mapa-de-carpetas) y [Diseño](../DESIGN.md).

## Alcance incluido

- Crear y verificar un archivo completo sin conexión desde **Ajustes → Respaldo y restauración** (producto, CA-01).
- Elegir dónde guardarlo y compartirlo manualmente mediante Android, por ejemplo por WhatsApp o Google Drive (producto, CA-02).
- Seleccionar una copia, validarla, confirmar el reemplazo y recuperar todos los datos con protección ante fallos (producto y arquitectura, CA-03 a CA-07).
- Mantener el diseño actual y los mensajes claros en español (diseño, CA-08).

## Fuera de alcance

- Sincronización automática en la nube.
- Cuentas de usuario y servidores.
- Combinación de datos de dos respaldos.
- Respaldos automáticos programados.

## Datos y entidades

| Entidad o dato | Operación esperada | Restricción |
| --- | --- | --- |
| Configuración del negocio | Exportar y restaurar | Conservar nombre y moneda |
| Productos y categorías | Exportar y restaurar | Conservar precios y costos |
| Inventario | Exportar y restaurar | Conservar existencias e historial |
| Ventas | Exportar y restaurar | Conservar detalles y costos históricos |
| Clientes y fiados | Exportar y restaurar | Conservar saldos y relaciones |
| Abonos | Exportar y restaurar | Conservar historial de pagos |
| Finanzas | Exportar y restaurar | Conservar ingresos y gastos |

## Flujos o endpoints esperados

| Flujo o método y ruta | Actor y entrada | Resultado observable |
| --- | --- | --- |
| Crear respaldo | El dueño pulsa el botón | Archivo completo y verificado |
| Guardar | El dueño elige el destino | Copia guardada o aviso si falla la escritura |
| Compartir | El dueño solicita compartir la copia | Android permite elegir la aplicación |
| Restaurar | El dueño selecciona un archivo válido | Solicitud de confirmación |
| Confirmar restauración | El dueño acepta el reemplazo | Información recuperada o reversión automática ante fallo |
| Cancelar | El dueño rechaza la operación | Datos actuales intactos |
| Archivo dañado | El dueño selecciona un archivo inválido | Error explicativo sin pérdida de datos |

## Reglas de seguridad del corte

- Validar la integridad y compatibilidad del archivo antes de restaurar.
- Crear una copia temporal de seguridad antes del reemplazo y recuperar automáticamente la base anterior ante un fallo.
- Advertir que el respaldo contiene información privada. Compartir solo por acción del dueño.
- Mantener las operaciones locales sin conexión. Si se deniega el acceso al archivo, detener la operación y conservar los datos actuales.
- Autenticación y roles remotos — No aplica por el modelo de [dueño único local](../ARCHITECTURE.md#fronteras-de-seguridad).

## Criterios de aceptación

- [ ] **CA-01** — Crear un respaldo completo sin conexión.
- [ ] **CA-02** — Guardarlo y compartirlo mediante Android.
- [ ] **CA-03** — Restaurarlo en una instalación nueva y recuperar todos los registros.
- [ ] **CA-04** — Rechazar archivos dañados, ajenos o incompatibles.
- [ ] **CA-05** — Solicitar confirmación antes de reemplazar información.
- [ ] **CA-06** — Conservar los datos originales ante cancelaciones o fallos.
- [ ] **CA-07** — Mostrar correctamente los saldos, ganancias, deudas e inventario después de restaurar.
- [ ] **CA-08** — Mantener el diseño visual actual y mostrar mensajes claros en español.
