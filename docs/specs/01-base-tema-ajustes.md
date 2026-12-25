# Spec del corte 01 — Base Flutter, SQLite, tema cálido y ajustes del negocio

## Objetivo

El dueño/a del negocio necesita una base funcional del APK 100 % offline que abra con la identidad visual cálida aprobada, navegue entre las 4 secciones principales (`Inicio`, `Stock`, `Deudas`, `Finanzas`) y `Ajustes`, inicialice la base de datos SQLite local (`drift`) y permita configurar y persistir el nombre de su negocio y su moneda (por defecto `S/`).

Fuentes: [PRODUCT.md](../PRODUCT.md), [ARCHITECTURE.md](../ARCHITECTURE.md) y [DESIGN.md](../DESIGN.md).

## Alcance incluido

- Creación de la estructura base del proyecto Flutter respetando el mapa de carpetas de `ARCHITECTURE.md` (`lib/app/`, `lib/core/`, `lib/features/settings/`, placeholders limpios para `dashboard`, `catalog`, `debts`, `finance`).
- Configuración de dependencias base: `flutter_riverpod`, `drift`, `sqlite3_flutter_libs`, `path_provider`, `path`, `intl`, `fl_chart`, y sus dev dependencies (`drift_dev`, `build_runner`, `flutter_test`, `flutter_lints`).
- Implementación del tema y tokens visuales de `DESIGN.md` en `lib/app/theme/app_tokens.dart` y `lib/app/theme/app_theme.dart` (paleta cálida crema `#FAF6F0`, terracota `#C84B31`, verde palta `#2D6A4F`, ámbar lúcuma `#B76E00`, vino `#9B2C2C`, tipografía con `tabular-nums`).
- Navegación responsiva: `NavigationBar` inferior en móvil (`< 600 dp`) y `NavigationRail` lateral en pantalla ancha (`≥ 600 dp`) con las 4 pestañas (`Inicio`, `Stock`, `Deudas`, `Finanzas`) y acceso a `Ajustes` desde el encabezado.
- Base de datos SQLite local inicial (`AppDatabase` en `lib/core/database/`) con tabla `business_settings` y `schemaVersion = 1`.
- Pantalla **Ajustes** para ver y editar: nombre del negocio, símbolo de moneda (ej. `S/`, `$`, `USD`, `COP`, `MXN`) y aviso de alerta de stock bajo por defecto (entero `≥ 0`, por defecto `5`).
- Formateador de moneda centralizado (`intl`) en `lib/core/utils/currency_formatter.dart`.
- Configuración de comandos Flutter en `scripts/verify.sh` (manteniendo los controles `check_layers.py` y `check_placement.py`).

## Fuera de alcance

- Gestión de productos y stock (corte `02`).
- Registro de ventas contado/fiadas (corte `03`).
- Clientes, fiados y abonos (corte `04`).
- Ingresos extra, gastos y gráfico de anillo (corte `05`).
- Cálculos reales y gráficos de la pantalla maestra `Inicio / Resumen` (corte `06`).
- Exportación/importación de archivo de respaldo SQLite (corte `07`).
- Sincronización en la nube, login o bloqueo por PIN.

## Datos y entidades

| Entidad o dato | Operación esperada | Restricción |
| --- | --- | --- |
| `BusinessSettings` (`business_settings`) | Lectura inicial y actualización (upsert de registro único `id = 1`) | `businessName`: texto obligatorio no vacío (máx. 60 caracteres). `currencySymbol`: texto obligatorio no vacío (máx. 5 caracteres, por defecto `'S/'`). `defaultLowStockThreshold`: entero `≥ 0` (por defecto `5`). `updatedAt`: marca de tiempo local. |

## Flujos o endpoints esperados

| Flujo o método y ruta | Actor y entrada | Resultado observable |
| --- | --- | --- |
| Primer arranque de la app | Dueño/a abre la app sin datos previos | La app inicializa SQLite local con valores por defecto (`Mi Negocio`, `S/`, umbral `5`) y muestra la pantalla `Inicio` con el tema cálido y la barra de navegación. |
| Navegar entre pestañas | Dueño/a toca `Inicio`, `Stock`, `Deudas`, `Finanzas` o el icono `Ajustes` | Cambia de sección sin errores ni pérdida de estado; en móvil usa barra inferior (`< 600 dp`) y en ancho/tablet usa menú lateral (`≥ 600 dp`). |
| Editar ajustes del negocio (éxito) | Dueño/a en `Ajustes` cambia nombre (ej. `"Chupetes María"`), moneda (ej. `"S/"`) y umbral (ej. `4`) y guarda | Se persiste en SQLite, se muestra confirmación visual, el encabezado de `Inicio` muestra `"Chupetes María"` y persiste tras reiniciar la app. |
| Editar ajustes del negocio (error) | Dueño/a intenta guardar nombre vacío, moneda vacía o umbral negativo / no numérico | No se guarda en SQLite; se muestra mensaje de error claro en español junto al campo inválido y se conservan los datos anteriores. |

## Reglas de seguridad del corte

- No aplica autenticación ni roles remotos (app local de un solo dueño/a en su dispositivo según `ARCHITECTURE.md`).
- La base de datos SQLite se guarda únicamente en el directorio privado de la aplicación (`getApplicationDocumentsDirectory()`); sin permisos de red ni envío de datos externos.
- Toda entrada del formulario de ajustes se valida en la capa de dominio (`domain`) antes de persistirse en `data`.

## Criterios de aceptación

- [ ] **CA-01** — Dado el primer arranque sin base de datos previa, al abrir la app, se crea `business_settings` en SQLite con valores por defecto (`Mi Negocio`, `S/`, umbral `5`) y se muestra `Inicio` con el tema cálido (`#FAF6F0`, `#C84B31`, `#2D6A4F`).
- [ ] **CA-02** — Dado un dispositivo móvil (`< 600 dp`), al abrir la app, se muestra `NavigationBar` inferior con `Inicio`, `Stock`, `Deudas` y `Finanzas` y acceso a `Ajustes` en el encabezado; en pantalla ancha (`≥ 600 dp`), se muestra `NavigationRail` lateral.
- [ ] **CA-03** — Dado el usuario en `Ajustes`, al ingresar nombre `"Chupetes María"`, moneda `"$"` y umbral `4` y guardar, se persiste en SQLite y el cambio se refleja en el encabezado y en el formateador de moneda incluso tras recargar la app.
- [ ] **CA-04** — Dado el usuario en `Ajustes`, al intentar guardar nombre vacío, moneda vacía o umbral `< 0`, la validación de dominio rechaza la operación, muestra error legible en español y mantiene sin cambios el registro previo en SQLite.
- [ ] **CA-05** — Dado el proyecto completo de este corte, al ejecutar `python3 scripts/check_layers.py` y `python3 scripts/check_placement.py`, ambos controles terminan con código `0` (sin importaciones prohibidas ni clases mal ubicadas).
- [ ] **CA-06** — Dado el proyecto de este corte, al ejecutar pruebas unitarias de dominio (validación de `BusinessSettings` y `CurrencyFormatter`) y prueba de integración con SQLite en memoria (lectura/actualización/persistencia), todas pasan.
