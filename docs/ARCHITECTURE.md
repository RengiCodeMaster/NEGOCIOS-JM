# Arquitectura

## Estilo arquitectónico

- **Estilo** — [Estilo elegido y motivo de la elección.]
- **Componentes** — [Componentes principales y responsabilidad de cada uno.]

## Mapa de carpetas

| Ruta | Responsabilidad |
| --- | --- |
| [Ruta principal] | [Qué contiene y qué responsabilidad tiene.] |

## Dependencias e importaciones

- **Dirección permitida** — `[carpeta que importa] → [carpeta que puede importar]`.
- **Importaciones prohibidas** — `[carpeta que importa] → [carpeta que queda fuera de su frontera]`.

## Fronteras de seguridad

- **Autenticación** — [Dónde se verifica la identidad y en qué puntos de entrada.]
- **Autorización** — [Dónde se comprueban los permisos sobre cada acción y recurso protegido.]
- **Secretos** — [Dónde se almacenan, cómo se inyectan y qué componentes pueden leerlos.]

## Comandos de verificación

Anota aquí las adaptaciones del stack y aplícalas en los scripts y en CI. Incluye la preparación del entorno de pruebas y las integraciones necesarias.

| Verificación | Directorio de ejecución | Comando |
| --- | --- | --- |
| Tipos, lint y pruebas unitarias | Raíz | `bash scripts/verify.sh` |
| Seguridad | Raíz | `bash scripts/security-scan.sh` |
| Versión candidata | Raíz | `bash scripts/verify.sh --release` |
