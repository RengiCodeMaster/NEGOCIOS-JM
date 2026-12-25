# Diseño de interfaz

## Pantalla maestra

- **Usuario y tarea principal** — Dueño/a del negocio (ej. vendedora de chupetes y gelatinas) que abre la app para entender visualmente en segundos cómo va su día/semana (si está ganando o gastando de más), qué producto le deja más ganancia, cuánto le deben (fiados), qué se está acabando y registrar una venta en un toque.
- **Referencia** — Vista de referencia **Inicio / Resumen** (móvil `360–412 dp` con barra inferior y tablet/horizontal `≥ 600 dp` con menú lateral y gráficos en 2 columnas). Se implementará en el primer corte de interfaz respetando el esquema aprobado en el chat.
- **Aprobación** — Aprobado por el usuario en el chat el `2026-12-25` (versión `v1.0`).

### Gráficos incluidos (librerías probadas y 100 % offline)

- **`fl_chart`** (canvas nativo de Flutter, ligero, sin red y con *tooltips* táctiles):
  1. **Barras comparativas «¿Cómo voy?» (Entró vs. Gastó)** — En *Inicio*, compara por día/semana dinero que entró (verde palta) vs. gastos (vino suave).
  2. **Anillo «¿En qué se fue mi plata?»** — En *Finanzas* (y en tablet dentro de *Inicio*), desglosa gastos por categoría con porcentaje y total en el centro.
- **Widgets nativos optimizados (`FractionallySizedBox` / `CustomPainter`, 60 fps)**:
  3. **Barras horizontales «Lo que más deja ganancia»** — Top 3–5 productos del periodo.
  4. **Barra de progreso de cobro** — En *Deudas / Fiados*, cobrado (verde) vs. pendiente (ámbar).
  5. **Medidor de nivel de stock** — En *Stock* y alertas de *Inicio* (verde suficiente, ámbar por acabarse, rojo agotado).

## Identidad y recursos

- **Dirección visual** — **Libreta de mostrador cálida**: papel crema claro, tipografía humanista amable, tinta espresso en vez de negro frío, y color con significado real (sin degradados neon ni plantillas genéricas).
- **Jerarquía** —
  1. **Acción principal:** botón `+ Vender` en terracota cálido, anclado para el pulgar.
  2. **Dato héroe:** `Ganancia neta` grande y clara, junto con `En caja` y `Fiados` en la cabecera.
  3. **Lectura visual:** gráfico de barras «¿Cómo voy?» seguido de «Lo que más deja ganancia».
  4. **Acción operativa:** alertas de stock bajo con barra de nivel y acceso directo a reponer.
- **Tokens** — Se definirán en `lib/app/theme/app_tokens.dart`:
  - **Color:**
    - `background`: `#FAF6F0` (crema cálido legible en exteriores).
    - `surface`: `#FFFFFF` · `surfaceMuted`: `#F2ECE2` · `border`: `#E6DDD0`.
    - `primary`: `#C84B31` (terracota/achiote — `+ Vender` y pestaña activa) · `onPrimary`: `#FFFFFF`.
    - `profit`: `#2D6A4F` (verde palta — ganancias e ingresos) · `profitSoft`: `#E6F2EC`.
    - `warning`: `#B76E00` (ámbar lúcuma — fiados y stock bajo) · `warningSoft`: `#FDF2DC`.
    - `expense`: `#9B2C2C` (vino sobrio — gastos y errores) · `expenseSoft`: `#FBE9E9`.
    - `textPrimary`: `#231C16` (espresso) · `textSecondary`: `#6B5E53`.
  - **Tipografía:** `Plus Jakarta Sans` empaquetada localmente en `assets/fonts/` (100 % offline) con `tabular-nums` en todos los montos. Monto héroe `34 sp` bold; títulos `18 sp` semibold; cuerpo `15 sp`; etiquetas de gráfico `12 sp` medium.
  - **Espaciado:** escala de `4 dp` (`4, 8, 12, 16, 20, 24, 32`); margen lateral `16 dp`.
  - **Bordes y sombras:** radio de tarjetas `18 dp`, botones `14 dp`, bordes de `1 dp` (`border`) en lugar de sombras artificiales.
- **Componentes** — En `lib/core/widgets/`: `AmountText`, `HeroBalanceCard`, `IncomeExpenseBarChart`, `TopProductsBarList`, `ExpenseDonutChart`, `DebtProgressBar`, `StockLevelMeter`, `MovementRow`, `PrimaryActionButton`, `EmptyStateView` y `ConfirmDialog`.
- **Iconos y movimiento** — Iconos redondeados nativos de Flutter (**Material Symbols Rounded**, cero peso extra), formateo de moneda/fechas con **`intl`**, y animaciones sutiles (`250 ms` ease-out) respetando `MediaQuery.disableAnimations`.

## Adaptación y accesibilidad

- **Móvil** — Vertical (`360–412 dp`), barra inferior con 4 pestañas (`Inicio`, `Stock`, `Deudas`, `Finanzas`) + `Ajustes` arriba. Áreas táctiles mínimas de `48 × 48 dp`. Gráficos legibles sin zoom ni scroll horizontal.
- **Escritorio** — No hay versión web en v1; en tablet o modo horizontal Android (`≥ 600 dp`) la navegación pasa a menú lateral (`NavigationRail`) y los gráficos se muestran en dos columnas.
- **Accesibilidad** — Contraste WCAG AA (`≥ 4.5:1`), resumen en texto acompañando cada gráfico (sin depender solo del color), etiquetas semánticas en iconos/botones y mensajes de error claros en español junto al campo correspondiente.
