# Spec del corte 08 — Firma digital y generación del APK de producción

## Objetivo

Generar el APK oficial de Negocios JM mediante GitHub Actions, con una firma permanente que permita futuras actualizaciones.

Fuentes — [Arquitectura](../ARCHITECTURE.md#comandos-de-verificación), [Runbook](../runbook.md#despliegue), [Producción](../produccion.md#antes-de-publicar) y especificación 08 aprobada en el chat.

## Alcance incluido

- Crear la clave de firma una única vez y proteger las credenciales mediante GitHub Secrets (runbook, CA-01).
- Conservar una copia de recuperación cifrada bajo control del dueño (especificación aprobada, CA-02).
- Automatizar la compilación optimizada de producción y verificar la firma del APK generado (arquitectura y runbook, CA-03 y CA-04).
- Bloquear la entrega ante fallos y permitir la descarga del APK firmado tras superar las verificaciones (producción, CA-05 y CA-06).

## Fuera de alcance

- Publicación en Google Play Store.
- Instalación de herramientas en la PC del usuario.
- Modificaciones de las funcionalidades existentes.

## Datos y entidades

| Entidad o dato | Operación esperada | Restricción |
| --- | --- | --- |
| Aplicación | Compilar Negocios JM | Mantener identidad |
| Versión | Generar 1.0.0 | Código de versión 2 |
| Firma | Conservar la clave permanente | Clave privada protegida |
| Archivo | Generar `Negocios-JM-v1.0.0.apk` | Compilación release |

## Flujos o endpoints esperados

| Flujo o método y ruta | Actor y entrada | Resultado observable |
| --- | --- | --- |
| Ejecutar el flujo de producción | Responsable autorizado selecciona la versión | Se comprueban requisitos y pruebas |
| Superar los controles | GitHub Actions recibe resultados favorables | Compila y firma |
| Verificar la firma | GitHub Actions comprueba el APK | APK disponible para descargar |
| Detectar un fallo | El flujo detecta credenciales incorrectas o controles pendientes | Entrega bloqueada |

## Reglas de seguridad del corte

- Ninguna contraseña ni clave privada quedará en el código o los registros.
- La firma de producción solo estará disponible para ejecuciones autorizadas. Sin permiso se bloquearán firma y entrega.
- Nunca se sustituirá automáticamente una clave existente.

## Criterios de aceptación

- [ ] **CA-01** — Generar y proteger la clave permanente.
- [ ] **CA-02** — Disponer de una copia de recuperación verificable.
- [ ] **CA-03** — Compilar el APK release en GitHub Actions.
- [ ] **CA-04** — Verificar la firma digital y la versión.
- [ ] **CA-05** — Bloquear la entrega ante credenciales incorrectas o controles pendientes.
- [ ] **CA-06** — Permitir descargar el APK firmado tras superar las verificaciones.
