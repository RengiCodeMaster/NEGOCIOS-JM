# Runbook

## Requisitos previos

- [Herramientas y versiones requeridas.]
- [Servicios locales o externos y accesos necesarios.]

## Variables de entorno

| Variable | Entorno | Obligatoria | Valor de ejemplo u origen |
| --- | --- | --- | --- |
| `NOMBRE_VARIABLE` | [Local o despliegue] | [Sí o no] | [Valor no sensible o referencia al gestor de secretos] |

## Inicio local

1. [Comando de instalación o preparación, si aplica.]
2. Ejecuta `[comando exacto de inicio]` desde `[directorio]`.
3. Abre `[URL local]`.

## Seed y acceso de prueba

- **Seed** — Ejecuta `[comando exacto de seed]` desde `[directorio]`.
- **URL de inicio de sesión** — `[URL local completa de login]`.

| Rol | Usuario o correo | Contraseña de prueba local |
| --- | --- | --- |
| [Rol] | [Cuenta generada por el seed] | [Contraseña exclusiva del entorno local] |

## Despliegue

1. [Destino, acceso requerido y artefacto o versión que se desplegará.]
2. [Comando o acción exacta de despliegue y orden de las migraciones, si aplican.]
3. [Comando o URL de verificación y resultado esperado.]

## Operación y reversión

- **Detección** — [Dónde consultar errores y métricas, umbral de alerta y quién responde.]
- **Reversión** — [Cuándo detener el despliegue, cómo restaurar la versión anterior y cómo comprobar el servicio.]
- **Datos** — [Si aplica, compatibilidad de las migraciones, respaldo y última prueba de restauración.]

Usa la [lista de producción](produccion.md) para decidir si la versión puede publicarse.
