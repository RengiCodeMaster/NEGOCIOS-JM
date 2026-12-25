# Producto

## Problema y objetivo

- **Problema** — Pequeños comerciantes y emprendedores (por ejemplo, quien vende chupetes, gelatinas u otros productos en casa o de forma ambulante) llevan sus cuentas en cuadernos o de memoria. Eso hace que pierdan control sobre cuánto stock les queda, cuánto ganaron realmente después de gastos, y quién les debe dinero (fiados) o cuánto han abonado. Además, suelen trabajar sin conexión constante a internet.
- **Objetivo** — Ofrecer una aplicación Android (APK) 100 % offline que permita al dueño del negocio registrar ventas, compras/gastos, stock y fiados desde su teléfono, y ver al instante su ganancia real y sus saldos pendientes. Se medirá por poder completar un ciclo diario completo (cargar stock, vender al contado y fiado, cobrar un abono, registrar un gasto y consultar la ganancia neta del día/mes) sin internet y en pocos toques.

## Usuarios y roles

| Usuario o rol | Necesidad principal | Acciones permitidas |
| --- | --- | --- |
| Dueño/a del negocio (administrador local único) | Controlar ventas, stock, fiados, ingresos, gastos y ganancia real desde su celular sin depender de internet. | Gestionar productos y categorías (ej. chupetes, gelatinas u otros), ajustar stock, registrar ventas (al contado o fiado), registrar clientes y abonos, registrar ingresos y gastos, consultar reportes de ganancia/caja, configurar negocio/moneda y exportar/importar respaldo local de su base de datos. |

## Flujos de la versión

| Flujo | Rol | Paso inicial | Pasos principales | Resultado esperado |
| --- | --- | --- | --- | --- |
| Configurar negocio y productos | Dueño/a | Abrir la app por primera vez | Definir nombre del negocio y moneda (por defecto `S/`, configurable); crear categorías/productos con precio de compra (costo unitario), precio de venta, unidad y stock inicial. | Catálogo listo para vender con margen unitario calculado y stock inicial registrado. |
| Registrar venta (contado o fiado) | Dueño/a | Tocar «Nueva venta» | Elegir uno o varios productos y cantidades; elegir medio de cobro (Efectivo, Yape/Plin/Transferencia u Otro) o marcar como **Fiado** asignando un cliente (nuevo o existente) y pago inicial opcional; confirmar. | Venta guardada; el stock se descuenta automáticamente; si es contado/pago inicial, suma a ingresos; si queda saldo, se registra como deuda del cliente. |
| Gestionar fiados y abonos | Dueño/a | Entrar a «Deudas / Fiados» | Ver lista de clientes con saldo pendiente; abrir un cliente para ver sus ventas fiadas e historial; registrar un abono total o parcial con medio de cobro. | El saldo pendiente del cliente disminuye; el abono queda registrado como ingreso en la caja del día. |
| Registrar ingresos y gastos | Dueño/a | Entrar a «Finanzas / Movimientos» | Elegir tipo (Gasto o Ingreso extra), categoría (insumos/mercadería, transporte, envases, servicios, otro), monto, fecha y nota opcional; opcionalmente vincular una compra de reposición a un producto para sumar stock. | Movimiento guardado; la caja y la ganancia neta del periodo se actualizan de inmediato. |
| Consultar stock y alertas | Dueño/a | Entrar a «Stock» | Revisar existencias por producto, ver indicador de stock bajo, registrar entrada (compra/producción propia) o ajuste/merma con motivo. | Stock actualizado con historial de movimientos (sin perder trazabilidad). |
| Consultar resumen y ganancias | Dueño/a | Abrir «Inicio / Resumen» | Seleccionar periodo (Hoy, Semana, Mes o rango); ver total vendido, ingresos cobrados, gastos, **ganancia neta**, total por cobrar (fiados) y valor del inventario. | El usuario sabe en un vistazo cuánto vendió, cuánto gastó, cuánto ganó realmente y quién le debe. |
| Respaldo y restauración local | Dueño/a | Entrar a «Ajustes → Respaldo» | Exportar un archivo de respaldo local de la base de datos (para guardarlo en el teléfono o compartirlo por WhatsApp/Drive manualmente) o restaurar desde un archivo previo. | Copia de seguridad verificada; ante cambio o pérdida de teléfono, los datos se pueden recuperar desde el último respaldo. |

## Reglas de negocio críticas

- **Sin internet obligatorio** — Toda operación de lectura y escritura funciona contra la base de datos local en el dispositivo; si el teléfono está en modo avión, la app no debe fallar ni bloquearse.
- **Consistencia de stock** — Cada venta confirmada descuenta el stock en una transacción atómica; si no hay stock suficiente, la app advierte claramente y pide confirmación antes de continuar (para no frenar una venta real si faltó cargar producción).
- **Costo histórico en ventas** — Al registrar una venta se guarda una copia del precio de venta y costo unitario de ese momento; cambiar el precio de un producto después no altera las ganancias de ventas pasadas.
- **Cálculo de ganancia vs. caja** — La app separa claramente *Caja / Flujo de dinero* (ventas al contado + abonos de fiados + ingresos extra menos gastos registrados) y *Ganancia estimada* (margen de ventas menos gastos operativos), evitando confundir dinero por cobrar (fiados) con dinero ya en mano.
- **Integridad de deudas y abonos** — Un abono no puede ser menor o igual a 0 ni superar el saldo pendiente del cliente; si una venta fiada tiene pago inicial, solo el saldo restante suma a deuda.
- **Eliminación segura** — No se borran físicamente productos ni clientes que tengan historial de ventas o deudas; se archivan/desactivan para no romper reportes históricos.

## Condiciones de entrega

- **Flujos imprescindibles** — Alta/edición de productos con stock, venta contado y fiado con descuento automático de stock, registro de abonos, registro de ingresos/gastos, resumen de ganancias/caja/fiados y exportación/restauración de respaldo local, todo operando 100 % offline en APK Android.
- **Calidad** — APK instalable en Android 8.0+ (API 26+); arranque en frío en < 3 s en gama media/baja; operaciones CRUD y resumen en < 200 ms con miles de movimientos; botones táctiles amplios y texto legible para uso rápido con una mano.
- **Datos y recuperación** — Base de datos SQLite local transaccional en almacenamiento privado de la app (sobrevive a reinicios y actualizaciones del APK). Ante desinstalación o robo, los datos se recuperan mediante el respaldo exportado por el usuario; no hay servidor en la nube en esta versión.

## Fuera de esta versión

- Sincronización en la nube, cuentas de usuario remotas o acceso multi-dispositivo en tiempo real.
- Múltiples usuarios/cajeros con permisos diferenciados dentro del mismo negocio.
- Facturación electrónica (SUNAT / AFIP / etc.) o integración con pasarelas de pago.
- Escáner de código de barras e impresión térmica Bluetooth.
- Versión iOS / web (el objetivo actual es APK Android).
- Recordatorios automáticos por WhatsApp API.
- Bloqueo por PIN/biometría (reservado para una futura versión).

## Stack elegido

- **Lenguajes, runtimes y frameworks** — Flutter 3.x (Dart 3.x) con Riverpod para gestión de estado y arquitectura por capas (presentación, dominio, datos).
- **Persistencia** — SQLite local mediante `drift` (esquema tipado, migraciones seguras y transacciones ACID) en el almacenamiento privado del teléfono.
- **Infraestructura** — Sin backend ni servidores en esta versión; distribución mediante APK Android compilado localmente o por CI.
