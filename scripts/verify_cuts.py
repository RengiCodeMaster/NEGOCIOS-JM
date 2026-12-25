"""Comprobaciones documentales del harness. El consentimiento se verifica en el chat."""
import re
import subprocess
import sys
from hashlib import sha256
from pathlib import Path

SPECS = Path("docs/specs")
PLANS = Path("docs/plans")
INDEX = SPECS / "index.md"
PERMISSION_STATUS = {"Solicitud sin autenticar": "401", "Cuenta autenticada sin permiso": "403"}

# SHA-256 del contenido de 06270e6 sin retornos de carro, compatible con LF y CRLF.
TEMPLATES = {
    "spec.md": "978611424e50bc0565dcedc1b2ce882ff7433c115a71ff840faab0b62c3948ee",
    "qa-report.md": "6a646e340ea03b7c0c5ce32ecc4b2aa60a3a1f0cfd9f218c8d0560f3728664b6",
    "plan.md": "ad657ad9477d4154b3a551d572c892f93d472910c375ddecbbc89f4c94e2046f",
    "adr.md": "a4ce40f1be10e6d97f3f94c0f02f323e775eeadce5dc59f920a27017f8822933",
    "pentest-report.md": "47cd60809ad8b424e523a1920ebd6864c503b1ddddbd4b3d50cc6c3a15f51f2f",
}


def require(ok, message):
    if not ok:
        raise SystemExit(f"Error: {message}")


def check_templates():
    for name, expected in TEMPLATES.items():
        path = Path("docs/templates") / name
        require(path.is_file() and sha256(path.read_bytes().replace(b"\r", b"")).hexdigest() == expected,
                f"Plantilla original modificada o ausente: {path}")


def read(path):
    require(path.is_file(), f"Falta {path}")
    return path.read_text(encoding="utf-8").strip()


def cells(line):
    return [cell.strip() for cell in line.strip()[1:-1].split("|")]


def without_comments(text):
    return re.sub(r"<!--.*?(?:-->|\Z)", "", text, flags=re.DOTALL)


def document(path, template):
    def structure(text):
        lines = text.splitlines()
        return [line for i, line in enumerate(lines)
                if line.startswith("## ") or (i + 1 < len(lines) and lines[i + 1].startswith("| ---"))]

    text = read(path)
    if template == "qa-report.md":
        text = without_comments(text).strip()
    original = read(Path("docs/templates") / template)
    require(structure(text) == structure(original), f"Revisa secciones y tablas de {path}")
    for field in re.findall(r"\[[^]\n]+\]", original):
        require(field == "[ ]" or field not in text, f"Campo sin completar en {path}: {field}")
    return text


def spec_criteria(spec, path):
    visible = without_comments(spec)
    sections = visible.split("\n## ")[1:]
    require(len(sections) == spec.count("\n## "), f"Sección oculta en {path}")
    for section in sections:
        title, _, body = section.partition("\n")
        # Las cabeceras de las tablas y los guiones de una lista no cuentan como contenido.
        body = re.sub(r"^\|[^\n]*\n\| ---[^\n]*", "", body, flags=re.MULTILINE)
        content = body.strip(" \t\r\n|-*")
        require(any(c.isalnum() for c in content) and not re.fullmatch(r"no aplica\W*", content, re.IGNORECASE),
                f"Completa la sección {title} en {path}")
    ids = re.findall(r"^- \[[ xX]\] \*\*(CA-\d+)\*\* — \S.+", sections[-1], re.MULTILINE)
    require(ids and len(set(ids)) == len(ids) and set(re.findall(r"CA-\d+", spec)) == set(ids),
            f"Faltan criterios o hay duplicados en {path}")
    return set(ids)


def version():
    # La última entrega cubre el conjunto de código. Los informes anteriores son históricos.
    # Solo los documentos de trabajo quedan fuera. El código en esas carpetas también cuenta.
    paths = ["--", ".", ":(exclude,glob)docs/specs/*.md", ":(exclude,glob)docs/plans/*.md",
             ":(exclude,glob)docs/security/reports/*.md"]
    require(not subprocess.run(["git", "diff", "--quiet", *paths], check=False).returncode and
            not subprocess.check_output(["git", "ls-files", "--others", "--exclude-standard", *paths]),
            "Hay cambios sin preparar fuera de los informes y cortes. Verifica la versión exacta en Git.")
    return sha256(subprocess.check_output(["git", "ls-files", "-sz", *paths])).hexdigest()


def check_qa(path, spec, plan, name, criteria):
    report = document(path, "qa-report.md")
    require(f"]({name})" in report and report.count("**Entorno**") == 1, f"Revisa spec y entorno en {path}")
    env = re.search(r"^- \*\*Entorno\*\* — (.+) · (.+) · ([0-9a-f]{64}) · ([0-9a-f]{64})$", report, re.MULTILINE)
    require(env and all(v.strip() for v in env.groups()), f"Falta entorno, revisor o versión en {path}")
    require(env[4] == contract(spec, plan), f"Cambió la spec o el plan de {path}")
    parts = report.split("\n## ")
    require(all(part.partition("\n")[2].strip() for part in parts[1:]), f"Sección vacía en {path}")
    require(report.count("**APROBADO**") == 1 and not re.search(r"DEVUELTO|\|\s*FAIL\s*\|", report) and
            re.fullmatch(r"Veredicto\s+\*\*APROBADO\*\* — \S.+", parts[-1]), f"Revisa veredicto de {path}")
    seen = set()
    for section, width in zip(parts[1:4], [3, 4, 4]):
        rows = [cells(line) for line in section.splitlines() if line.strip().startswith("|")][2:]
        require(rows, f"Tabla sin resultados en {path}")
        if section.startswith("Pruebas negativas"):
            for case in (*PERMISSION_STATUS, "Acceso a datos ajenos"):
                require(any(row and row[0] == case for row in rows), f"Falta caso {case} en {path}")
        for row in rows:
            require(len(row) == width and all(row), f"Fila incompleta en {path}")
            if width == 3:
                require(row[0] not in seen and row[1] == "PASS" and len(row[2].split()) >= 3,
                        f"Revisa resultado o evidencia de {row[0]} en {path}")
                seen.add(row[0])
            else:
                result = row[1] if section.startswith("Pruebas en navegador") else row[-1]
                require(result == "PASS" or result.startswith("No aplica — "), f"Prueba sin resolver en {path}")
                if section.startswith("Pruebas negativas") and result == "PASS":
                    if row[0] in PERMISSION_STATUS:
                        required = PERMISSION_STATUS[row[0]]
                        require(row[1] == required, f"{path}, {row[0]}: la plantilla exige HTTP {required}")
                    expected = re.search(r"\b[1-5]\d\d\b", row[1])
                    if expected:
                        # Un segundo estado contradictorio invalida PASS. Excluye rutas y latencias.
                        observed = re.findall(r"(?<![\w/#-])[1-5]\d\d\b(?!\s*ms\b)", row[2])
                        require(set(observed) == {expected[0]},
                                f"{path}, {row[0]}: HTTP esperado {expected[0]}, observado {row[2]}")
    require(seen == criteria, f"Los criterios no coinciden en {path}")
    return env[3]


def contract(spec, plan):
    return sha256((spec + "\n" + plan).encode()).hexdigest()


def verify(mode):
    lines = [line.strip() for line in read(INDEX).splitlines() if line.strip()]
    header = "| ID | Nombre del corte | Depende de | Estado | Enlace a spec |"
    require(header in lines, "Falta la cabecera del índice")
    table = lines[lines.index(header) + 1:]
    require(table and table[0] == "| --- | --- | --- | --- | --- |", "Falta separador del índice")
    states, files = {}, {INDEX}
    latest = None
    for line in table[1:]:
        row = cells(line)
        require(line.startswith("|") and line.endswith("|") and len(row) == 5, f"Fila inválida: {line}")
        key, title, deps, state, link = row
        require(key.isdigit() and key not in states, f"ID inválido o repetido: {key}")
        require(title.startswith(("Estándar — ", "Crítico — ")), f"Indica riesgo de {key}")
        require(state in ("pendiente", "en-curso", "qa", "listo"), f"Estado inválido de {key}")
        for dep in ([] if deps in ("—", "-") else deps.split(",")):
            dep = dep.strip()
            require(dep in states and (state == "pendiente" or states[dep] == "listo"),
                    f"Dependencia inválida o pendiente de {key}: {dep}")
        states[key] = state
        match = re.fullmatch(r"\[[^]]+\]\((?:\./)?(" + key + r"-[\w-]+\.md)\)", link)
        require(match, f"Enlace inválido de {key}")
        name = match[1]
        spec_path, plan_path = SPECS / name, PLANS / name
        qa = spec_path.with_suffix(".qa.md")
        files.update((spec_path, plan_path, qa))
        if state == "pendiente" and not spec_path.exists():
            require(not plan_path.exists() and not qa.exists(), f"Plan o QA sin spec de {key}")
            continue
        spec = document(spec_path, "spec.md")
        criteria = spec_criteria(spec, spec_path)
        plan = ""
        if plan_path.exists() or (title.startswith("Crítico") and state != "pendiente"):
            plan = document(plan_path, "plan.md")
            body = plan.partition("\n## Tareas\n")[2].partition("\n## ")[0]
            body = without_comments(body)
            tasks = re.findall(r"^\s*[-*] \[[ xX]\] (.*)$", body, re.MULTILINE)
            refs = [set(re.findall(r"CA-\d+", task)) for task in tasks]
            require(f"](../specs/{name})" in plan and refs and all(ids and ids <= criteria for ids in refs),
                    f"Revisa enlace y tareas por criterio en {plan_path}")
            missing = criteria - set().union(*refs)
            require(not missing, f"Sin tarea en {plan_path}: {', '.join(sorted(missing))}")
        if mode == key:
            print(f"{version()} · {contract(spec, plan)}")
            return
        if state == "listo":
            latest = check_qa(qa, spec, plan, name, criteria)

    require(mode in ("", "--ci", "--release"), f"Corte no encontrado: {mode}")
    extra = (set(SPECS.glob("*.md")) | set(PLANS.glob("*.md"))) - files
    require(not extra, f"Documentos fuera del índice: {extra}")
    active = [key for key, state in states.items() if state in ("en-curso", "qa")]
    if mode == "--release":
        require(latest and not active, f"Se requiere una entrega lista y sin cortes abiertos: {active}")
        require(not subprocess.check_output(["git", "status", "--porcelain", "--untracked-files=normal"]),
                "La versión candidata debe coincidir con el commit, incluidos el índice y los informes.")
    if latest and not active:
        require(latest == version(), "El código cambió desde el último QA. Repite la revisión.")


if __name__ == "__main__":
    check_templates()
    verify(sys.argv[1] if len(sys.argv) > 1 else "")
