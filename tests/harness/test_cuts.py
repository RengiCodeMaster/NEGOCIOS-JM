"""Regresiones del harness en un repositorio temporal aislado."""
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def run(*cmd, error=None):
    env = dict(os.environ, PYTHONUTF8="1")
    for variable in ("GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE", "GIT_COMMON_DIR"):
        env.pop(variable, None)
    result = subprocess.run(cmd, cwd=repo, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, check=False)
    output = result.stdout.decode("utf-8", errors="replace").strip()
    if error is None and result.returncode or error is not None and (not result.returncode or error not in output):
        raise AssertionError((cmd, error, output))
    return output


def save(path, text):
    path.write_text(text, encoding="utf-8")


def template(name):
    text = (repo / "docs/templates" / name).read_text(encoding="utf-8")
    return re.sub(r"\[[^]\n]+\]", lambda m: "[ ]" if m[0] == "[ ]" else "Ejemplo local", text)


with tempfile.TemporaryDirectory() as tmp:
    repo = Path(tmp)
    shutil.copytree(ROOT / "docs/templates", repo / "docs/templates")
    for name in ("scripts/verify.sh", "scripts/verify_cuts.py", "scripts/security-scan.sh", "scripts/project-files.sh",
                 ".githooks/pre-commit", "docs/security/checklist-appsec.md"):
        (repo / name).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy(ROOT / name, repo / name)
    for skill in ("planear-corte", "qa-corte", "ui-ux", "pentest"):
        directory = Path(".agents/skills") / skill
        (repo / directory).mkdir(parents=True)
        shutil.copy(ROOT / directory / "SKILL.md", repo / directory)
    (repo / "docs/specs").mkdir()
    (repo / "docs/plans").mkdir()
    for doc in (ROOT / "docs").glob("*.md"):
        shutil.copy(doc, repo / "docs")
    shutil.copy(ROOT / "AGENTS.md", repo)
    shutil.copy(ROOT / "README.md", repo)
    run("git", "init", "-q")
    run("git", "config", "core.autocrlf", "false")
    index = repo / "docs/specs/index.md"
    header = (ROOT / "docs/specs/index.md").read_text(encoding="utf-8").split("| --- | --- | --- | --- | --- |")[0] + "| --- | --- | --- | --- | --- |\n"
    save(index, header)
    # Probar las copias temporales sin tocar las plantillas del proyecto.
    for name in ("spec.md", "plan.md", "qa-report.md", "adr.md", "pentest-report.md"):
        copy = repo / "docs/templates" / name
        content = copy.read_bytes().replace(b"\r", b"")
        copy.write_bytes(content + b"!")
        run(sys.executable, "scripts/verify_cuts.py", error="Plantilla original modificada")
        copy.write_bytes(content.replace(b"\n", b"\r\n"))
    run(sys.executable, "scripts/verify_cuts.py")
    copy = repo / "docs/templates/spec.md"
    content = copy.read_bytes()
    copy.write_bytes(b"")
    run(shutil.which("bash"), "scripts/verify.sh", error="Plantilla original modificada")
    copy.unlink()
    run(sys.executable, "scripts/verify_cuts.py", error="Plantilla original modificada")
    copy.write_bytes(content)
    # El proyecto temporal usa sensores reales y mínimos para su arquitectura de ejemplo.
    verify = repo / "scripts/verify.sh"
    base = re.sub(r"^project_(\w+)=\(.*\)$", r"project_\1=()", verify.read_text(encoding="utf-8"), flags=re.MULTILINE)
    verify.write_bytes(base.encode())
    command = [shutil.which("bash"), "scripts/verify.sh"]
    run(*command)
    (repo / "src").mkdir()
    save(repo / "src/.gitkeep", "")
    run(*command)
    # Aislar la selección del auditor sin descargar paquetes ni consultar servicios externos.
    scanner = repo / "scripts/security-scan.sh"
    default_scan = re.sub(r"^project_audit=\(.*\)$", "project_audit=()", scanner.read_text(encoding="utf-8"),
                          flags=re.MULTILINE)
    scanner.write_bytes(default_scan.encode())
    scan = [shutil.which("bash"), "-c",
            'gitleaks(){ :; }; semgrep(){ :; }; npm(){ :; }; pip-audit(){ :; }; source scripts/security-scan.sh']
    run(*scan)
    verify.write_bytes(base.replace("project_verify=()", "project_verify=(test -d src)").encode())
    run(*command)
    verify.write_bytes(base.encode())
    for source in ("lib/build/main.py", "server/Main.scala"):
        (repo / source).parent.mkdir(parents=True)
        save(repo / source, "class Example {}")
        run(*command, "--ci", error="Falta project_layers")
        run(*scan, error="Configura project_audit")
        (repo / source).unlink()
    save(repo / "package.json", "{}")
    save(repo / "package-lock.json", "{}")
    save(repo / "server/main.ts", "export const ready = true")
    run(*scan)
    save(repo / "server/api.py", "ready = True")
    run(*scan, error="api.py")
    save(repo / "requirements.txt", "")
    run(*scan)
    extra = repo / "server/otro modulo"
    extra.mkdir()
    for filename in ("main.zig", "Main.scala", "main.go"):
        save(extra / filename, "example")
        run(*scan, error=filename)
        (extra / filename).unlink()
    (repo / "package.json").unlink()
    run(*scan, error="main.ts")
    (repo / "server/main.ts").unlink()
    run(*scan)
    (repo / "server/api.py").unlink()
    (repo / "requirements.txt").unlink()
    save(repo / "package.json", "{}")
    save(repo / "server/Cargo.toml", "[package]")
    run(*scan, error="Cargo.toml")
    scanner.write_bytes(default_scan.replace("project_audit=()", "project_audit=(test -s server/Cargo.toml)").encode())
    run(*scan)
    (repo / "server/Cargo.toml").unlink()
    run(*scan, error="test terminó con código")
    scanner.write_bytes(default_scan.encode())
    (repo / "package.json").unlink()
    (repo / "package-lock.json").unlink()
    with tempfile.TemporaryDirectory(dir=repo) as folder:
        ui = Path(folder) / "ui"
        ui.mkdir()
        view = ui / "view.py"
        save(view, "import services\n")
        run(*command, error="Falta project_layers")
        save(Path(folder) / "layers.sh", 'set -eu\n! grep -q "^import database" "$1/view.py"\n')
        save(Path(folder) / "placement.sh", 'set -eu\ntest ! -e "$1/repository.py"\n! grep -q "SELECT " "$1/view.py"\n')
        path = Path(folder).name
        configured = base.replace("project_verify=()", f"project_verify=(test -f {path}/ui/view.py)")
        configured = configured.replace("project_layers=()", f"project_layers=(bash {path}/layers.sh {path}/ui)")
        verify.write_bytes(configured.encode())
        run(*command, "--ci", error="Falta project_placement")
        configured = configured.replace("project_placement=()", f"project_placement=(bash {path}/placement.sh {path}/ui)")
        verify.write_bytes(configured.encode())
        run(*command, "--ci")
        save(view, "import database\n")
        run(*command, error="dependencias entre capas")
        save(view, 'query = "SELECT id FROM users"\n')
        run(*command, "--ci", error="ubicación y responsabilidades")
        save(view, "import services\n")
        save(ui / "repository.py", "import database\n")
        run(*command, error="ubicación y responsabilidades")
    verify.write_bytes(base.encode())
    first = "   | 01 | Crítico — Alta | — | qa | [Spec](01-alta.md) |\n"
    future = "| 02 | Estándar — Lista | 01 | pendiente | [Spec](02-lista.md) |\n"
    spec = index.parent / "01-alta.md"
    plan = repo / "docs/plans/01-alta.md"
    qa = index.parent / "01-alta.qa.md"
    check = [sys.executable, "scripts/verify_cuts.py"]
    save(spec, template("spec.md"))
    run(*check, error="fuera del índice")
    save(index, header + first)
    run(*check, error="01-alta.md")
    tasks = template("plan.md").replace("**Spec** — Ejemplo local", "**Spec** — [Spec](../specs/01-alta.md)")
    save(plan, tasks.replace("- [ ] Ejemplo local", "- [ ] Alta (CA-99)"))
    run(*check, error="tareas por criterio")
    valid_plan = tasks.replace("- [ ] Ejemplo local", "- [ ] Registrar alta (CA-01)")
    save(plan, valid_plan)
    original = template("spec.md")
    for empty in ("   ", "<!-- pendiente -->", "No aplica"):
        save(spec, original.replace("## Objetivo\n\nEjemplo local", "## Objetivo\n\n" + empty))
        run(*check, error="Objetivo")
    save(spec, original + "\n- [ ] **CA-02** — Rechazar un alta duplicada.\n")
    run(*check, error="CA-02")
    save(plan, valid_plan + "\n- [ ] Mención fuera de tareas (CA-02)\n")
    run(*check, error="CA-02")
    save(plan, valid_plan.replace("## Log", "<!--\n- [ ] Tarea omitida (CA-02)\n-->\n## Log"))
    run(*check, error="CA-02")
    save(plan, valid_plan.replace("CA-01", "CA-01, CA-02"))
    run(*check)
    save(plan, valid_plan.replace("## Log", "- [x] Rechazar duplicados (CA-02)\n\n## Log"))
    run(*check)
    save(spec, original)
    save(plan, valid_plan)
    save(index, header + first * 2)
    run(*check, error="repetido")
    save(index, header + first + future.replace("pendiente", "en-curso"))
    run(*check, error="Dependencia")
    save(index, header + first + future)
    run(*check, "--release", error="sin cortes abiertos")
    run("git", "add", ".")
    stamp = run(*check, "01")
    save(index, header + first.replace(" qa ", " listo ") + future)
    run(*check, error="01-alta.qa.md")
    report = template("qa-report.md").replace("**Spec** — Ejemplo local", "**Spec** — [Spec](01-alta.md)")
    report = report.replace("**Entorno** — Ejemplo local", "**Entorno** — local · QA1 · " + stamp)
    report = report.replace("| Ejemplo local | Ejemplo local | Ejemplo local |","| CA-01 | PASS | El alta fue registrada |",1)
    report = report.replace("| Ejemplo local | Ejemplo local | Ejemplo local | Ejemplo local |", "| Alta | PASS | Ninguno | Ninguno |")
    report = report.replace("| Ejemplo local |\n", "| PASS |\n").replace("**Ejemplo local** — Ejemplo local", "**APROBADO** — Verificado localmente")
    report = report.replace("401 | Ejemplo local", "401 | HTTP 401 sin sesión en 200 ms")
    report = report.replace("403 | Ejemplo local", "403 | 403 acceso denegado")
    for code in ("401", "403"):
        save(qa, report.replace(code, "200"))
        run(*check, error="HTTP")
        save(qa, report.replace(code + " |", "Permitido |"))
        run(*check, error="HTTP")
    for expected, observed in (("HTTP 401 sin sesión", "200"), ("403 acceso denegado", "HTTP 200 OK"),
                               ("HTTP 401 sin sesión", "401 esperado pero recibí 200"),
                               ("HTTP 401 sin sesión", "Sin evidencia")):
        save(qa, report.replace(expected, observed))
        run(*check, error="HTTP")
    save(qa, report.replace("403 acceso denegado | PASS", "Sin roles | No aplica — Flujo público"))
    run(*check)
    save(qa, report.replace("El alta fue registrada", "x"))
    run(*check, error="evidencia")
    row = "| CA-01 | PASS | El alta fue registrada |"
    save(qa, report.replace(row, f"<!--\n{row}\n-->"))
    run(*check, error="Tabla sin resultados")
    save(qa, report.replace("El alta fue registrada", "<!-- El alta fue registrada -->"))
    run(*check, error="Fila incompleta")
    save(qa, report.replace("**APROBADO**", "<!-- **APROBADO** -->"))
    run(*check, error="veredicto")
    save(qa, report.replace(row, row + "\n<!-- Nota de revisión -->"))
    run(*check)
    save(qa, report)
    run(*check, "--release", error="coincidir con el commit")
    run("git", "add", ".")
    save(repo / "local.txt", "fuera del commit")
    run("git", "config", "core.hooksPath", ".githooks")
    run("git", "-c", "user.email=test@example.invalid", "-c", "user.name=Regression",
        "-c", "commit.gpgSign=false", "commit", "--quiet", "-m", "Prueba local del hook")
    (repo / "local.txt").unlink()
    run(*check, "--release")
    reports = repo / "docs/security/reports"
    reports.mkdir(parents=True, exist_ok=True)
    save(reports / "revision.md", "# Revisión")
    assert run(*check, "01") == stamp
    for doc_dir in (spec.parent, plan.parent, reports):
        worker = doc_dir / "worker.py"
        save(worker, "print(1)\n")
        run(*check, error="sin preparar")
        run("git", "add", str(worker))
        assert run(*check, "01") != stamp
        run(*check, error="último QA")
        run("git", "rm", "--cached", str(worker))
        worker.unlink()
    run(*check)
    save(spec, spec.read_text(encoding="utf-8") + "\nCambio\n")
    run(*check, error="Cambió")
    save(spec, template("spec.md"))
    save(repo / "app.txt", "nuevo")
    run(*check, error="sin preparar")
    run("git", "add", "app.txt")
    run(*check, error="último QA")
    run("git", "rm", "--cached", "docs/specs/01-alta.qa.md")
    run(shutil.which("bash"), ".githooks/pre-commit", error="01-alta.qa.md")
    print("Regresiones de índice, plan, QA, entrega y commit correctas.")
