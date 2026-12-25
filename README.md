# Plantilla de harness de ingeniería

## Iniciar un proyecto

Sustituye los nombres de ejemplo. Elige una de las dos opciones.

**Desde una plantilla de GitHub** con GitHub CLI

```sh
gh repo create TU_ORG/NUEVO_PROYECTO --template ORG/REPO_PLANTILLA --private --clone
cd NUEVO_PROYECTO
```

**Copia local con degit**

```sh
npx degit ORG/REPO_PLANTILLA NUEVO_PROYECTO
cd NUEVO_PROYECTO
git init
```

## Activar los hooks desde Bash

El verificador usa Git, Bash y Python 3.9+ (`python3`, solo biblioteca estándar). El hook comprueba lo preparado en Git. Si hay cambios locales adicionales, usa una copia temporal del índice. La CI debe exigir los trabajos `verify` y `security` en la rama protegida. El escaneo de secretos cubre el historial disponible y el directorio local.

```sh
chmod +x scripts/verify.sh scripts/security-scan.sh .githooks/pre-commit
git config core.hooksPath .githooks
```

Si Git ignora los permisos, prepara esos archivos con `git add --chmod=+x scripts/verify.sh scripts/security-scan.sh .githooks/pre-commit`.

## Configurar el proyecto

1. Sigue las [pausas de aprobación](AGENTS.md#aprobación-humana-obligatoria) desde producto. Presenta una etapa a la vez y espera al usuario antes de escribirla.
2. Respeta el [flujo según el riesgo](AGENTS.md#cómo-elegir-el-flujo) y conserva las [plantillas](docs/templates/). Cada corte termina con QA independiente.
3. Consulta la [lista de producción](docs/produccion.md) al publicar.

Antes del QA deja la versión a evaluar en Git, sin cambios locales de código sin preparar. El último informe valida el código acumulado y cada informe conserva las huellas de su spec y plan. El script verifica coherencia documental. El agente debe comprobar el chat original y la independencia del revisor.

## Sensores del proyecto

1. Propón con la arquitectura las importaciones permitidas y prohibidas, las rutas y responsabilidades de cada capa, los comandos y las dependencias nuevas. Reutiliza el lint o las pruebas del stack.
2. Tras el sí, configura en la copia del proyecto las dos listas de argumentos de [verify.sh](scripts/verify.sh). Por ejemplo, si el proyecto define esos comandos, usa `project_layers=(npm run check:layers)` para las dependencias y `project_placement=(npm run check:placement)` para archivos fuera de su capa y operaciones indebidas como SQL en una vista. Cada comando debe analizar el proyecto y devolver error ante infracciones. Incluye los archivos nuevos. No uses comandos vacíos ni que siempre den éxito.
3. Prueba en aislamiento un caso válido, una importación prohibida, un archivo mal ubicado y una operación fuera de su capa. Verifica que cada infracción falle por la razón esperada. El QA revisa las responsabilidades que requieren criterio humano.
4. La plantilla vacía puede pasar. Al detectar código, ambos sensores son obligatorios en local, hook, CI y versión. El detector excluye los archivos del maestro, metadatos, formatos de documentación y configuración comunes, entornos y cachés. Revisa esas exclusiones según el stack. Activa ambos controles al introducir el primer código y registra en el runbook cualquier control adicional que dependa de módulos futuros.
5. Conserva tipos, lint y pruebas unitarias. Comprueba `bash scripts/verify.sh` y `bash scripts/verify.sh --ci`. Configura la auditoría de dependencias en `bash scripts/security-scan.sh` junto con Gitleaks y Semgrep.

En proyectos mixtos revisa cada módulo. npm y pip-audit se ejecutan juntos si ambos tienen manifiesto en la raíz. Si hay fuentes de otro lenguaje reconocido sin auditor, el escaneo exige `project_audit` aunque exista un manifiesto de npm o Python. Este comando debe cubrir **todos** los módulos porque sustituye las auditorías predeterminadas. La detección por extensión es orientativa. Para stacks no reconocidos o dependencias administradas por separado, configura el comando al aprobar la arquitectura.

## Comprobaciones del PR

Incluye estas casillas en el cuerpo del PR. Marca solo resultados comprobados para esa versión. Explica los bloqueos y los casos que no aplican.

- [ ] Pasó `bash scripts/verify.sh`.
- [ ] Pasó `bash scripts/security-scan.sh`.
- [ ] Pasaron las pruebas negativas aplicables con evidencia.
- [ ] Cada corte incluido tiene un informe de QA independiente aprobado y enlazado.
