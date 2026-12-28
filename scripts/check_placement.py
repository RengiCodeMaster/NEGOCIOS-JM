#!/usr/bin/env python3
"""Control 2: Comprueba ubicación de archivos, clases y operaciones permitidas por capa en lib/."""

from __future__ import annotations

import re
import sys
from pathlib import Path

# Mapa estructural aprobado en docs/ARCHITECTURE.md
ALLOWED_TOP = {"app", "core", "features", "main.dart"}
ALLOWED_APP_ENTRIES = {"di", "navigation", "theme", "app.dart"}
ALLOWED_CORE_DIRS = {"database", "errors", "utils", "widgets"}
ALLOWED_FEATURES = {"settings", "catalog", "sales", "debts", "finance", "dashboard"}
ALLOWED_FEATURE_LAYERS = {"domain", "data", "presentation"}
ALLOWED_PRESENTATION_SUBDIRS = {"widgets"}

CLASS_RE = re.compile(
    r"^\s*(?:abstract\s+)?(?:interface\s+)?(?:final\s+)?(?:base\s+)?(?:sealed\s+)?class\s+(\w+)"
    r"(?:\s+extends\s+([A-Za-z_]\w*))?",
    re.MULTILINE,
)
ABSTRACT_REPO_RE = re.compile(r"^\s*abstract\s+interface\s+class\s+(\w+Repository)\b", re.MULTILINE)
DRIFT_DB_ANNOTATION_RE = re.compile(r"@DriftDatabase\b")

WIDGET_BASE_CLASSES = {
    "StatelessWidget",
    "StatefulWidget",
    "ConsumerWidget",
    "ConsumerStatefulWidget",
    "InheritedWidget",
}

# Operaciones indebidas fuera de su capa (ej. SQL en vistas, I/O en dominio, red en app offline)
SQL_OPERATION_RE = re.compile(
    r"\b(?:customStatement|customSelect|NativeDatabase|LazyDatabase)\s*\("
    r"|['\"]\s*(?:SELECT\s+.+\s+FROM|INSERT\s+INTO|UPDATE\s+\w+\s+SET|DELETE\s+FROM)\b",
    re.IGNORECASE,
)
FILE_IO_RE = re.compile(r"\b(?:getApplicationDocumentsDirectory|getTemporaryDirectory)\s*\(|\b(?:File|Directory)\s*\(")
DI_OVERRIDE_RE = re.compile(r"\.(?:overrideWith|overrideWithValue)\s*\(")
NETWORK_OP_RE = re.compile(r"\b(?:HttpClient|WebSocket)\s*\(|\bSocket\.connect\s*\(")


def _check_directory_tree(lib_root: Path, errors: list[str]) -> None:
    for entry in sorted(lib_root.iterdir()):
        if entry.name not in ALLOWED_TOP:
            errors.append(
                f"{entry.as_posix()}: ruta no permitida en la raíz de lib/ (permitidas: {sorted(ALLOWED_TOP)})."
            )

    app_dir = lib_root / "app"
    if app_dir.exists():
        for entry in sorted(app_dir.iterdir()):
            if entry.name not in ALLOWED_APP_ENTRIES:
                errors.append(
                    f"{entry.as_posix()}: ubicación no permitida en lib/app/ (permitidas: {sorted(ALLOWED_APP_ENTRIES)})."
                )

    core_dir = lib_root / "core"
    if core_dir.exists():
        for entry in sorted(core_dir.iterdir()):
            if not entry.is_dir() or entry.name not in ALLOWED_CORE_DIRS:
                errors.append(
                    f"{entry.as_posix()}: en lib/core/ solo se permiten las carpetas {sorted(ALLOWED_CORE_DIRS)}."
                )

    features_dir = lib_root / "features"
    if features_dir.exists():
        for feature_dir in sorted(features_dir.iterdir()):
            if not feature_dir.is_dir():
                errors.append(f"{feature_dir.as_posix()}: no se permiten archivos sueltos en lib/features/.")
                continue
            if feature_dir.name not in ALLOWED_FEATURES:
                errors.append(
                    f"{feature_dir.as_posix()}: módulo no declarado en ARCHITECTURE.md "
                    f"(permitidos: {sorted(ALLOWED_FEATURES)})."
                )
            for layer_dir in sorted(feature_dir.iterdir()):
                if not layer_dir.is_dir() or layer_dir.name not in ALLOWED_FEATURE_LAYERS:
                    errors.append(
                        f"{layer_dir.as_posix()}: en lib/features/{feature_dir.name}/ "
                        f"solo se permiten domain/, data/ y presentation/."
                    )
                    continue
                if layer_dir.name in {"domain", "data"}:
                    for sub in sorted(layer_dir.iterdir()):
                        if sub.is_dir():
                            errors.append(
                                f"{sub.as_posix()}: subcarpeta no autorizada dentro de {layer_dir.name}/."
                            )
                elif layer_dir.name == "presentation":
                    for sub in sorted(layer_dir.iterdir()):
                        if sub.is_dir() and sub.name not in ALLOWED_PRESENTATION_SUBDIRS:
                            errors.append(
                                f"{sub.as_posix()}: en presentation/ solo se permite la subcarpeta widgets/."
                            )


def _zone_of(rel_parts: tuple[str, ...]) -> tuple[str, str | None, str | None]:
    top = rel_parts[0]
    if top == "main.dart":
        return ("main", None, None)
    if top == "app":
        sub = rel_parts[1] if len(rel_parts) >= 2 else None
        return ("app", sub, None)
    if top == "core":
        sub = rel_parts[1] if len(rel_parts) >= 2 else None
        return ("core", sub, None)
    if top == "features" and len(rel_parts) >= 3:
        return ("feature", rel_parts[1], rel_parts[2])
    return ("other", None, None)


def check_placement(lib_root: Path) -> list[str]:
    if not lib_root.exists():
        return []

    errors: list[str] = []
    _check_directory_tree(lib_root, errors)

    for dart_file in sorted(lib_root.rglob("*.dart")):
        if dart_file.name.endswith(".g.dart"):
            continue

        rel_parts = dart_file.relative_to(lib_root).parts
        rel_str = dart_file.as_posix()
        zone, sub, layer = _zone_of(rel_parts)

        if dart_file.name.endswith("_test.dart"):
            errors.append(f"{rel_str}: los archivos de prueba (*_test.dart) deben vivir en test/, no en lib/.")

        text = dart_file.read_text(encoding="utf-8")

        # 1. Prohibición global de operaciones de red (app 100% offline)
        if NETWORK_OP_RE.search(text):
            errors.append(f"{rel_str}: operación de red detectada; la arquitectura exige operación 100% offline.")

        # 2. Composición de DI (overrideWith) exclusiva de lib/app/di/
        if DI_OVERRIDE_RE.search(text) and not (zone == "app" and sub == "di"):
            errors.append(f"{rel_str}: overrideWith/overrideWithValue solo se permite en lib/app/di/.")

        # 3. Operaciones SQL/Drift prohibidas fuera de data/ y core/database/
        can_use_sql = (zone == "core" and sub == "database") or (zone == "feature" and layer == "data")
        if not can_use_sql and SQL_OPERATION_RE.search(text):
            errors.append(f"{rel_str}: operación SQL/Drift fuera de su capa (solo permitida en data/ o core/database/).")

        # 4. Acceso directo a archivos prohibido en domain/ y presentation/
        if zone == "feature" and layer in {"domain", "presentation"} and FILE_IO_RE.search(text):
            errors.append(f"{rel_str}: acceso a archivos/directorios prohibido en {layer}/ (mover a data/ o core/).")

        # 5. @DriftDatabase exclusivo de core/database/
        if DRIFT_DB_ANNOTATION_RE.search(text) and not (zone == "core" and sub == "database"):
            errors.append(f"{rel_str}: @DriftDatabase solo puede declararse en lib/core/database/.")

        # 6. Contratos abstractos *Repository exclusivos de domain/
        for repo_match in ABSTRACT_REPO_RE.finditer(text):
            repo_cls = repo_match.group(1)
            if not (zone == "feature" and layer == "domain"):
                errors.append(f"{rel_str}: contrato '{repo_cls}' debe ubicarse en features/<modulo>/domain/.")

        # 7. Ubicación de clases por responsabilidad y herencia real
        can_define_widgets = (
            zone == "app"
            or (zone == "core" and sub == "widgets")
            or (zone == "feature" and layer == "presentation")
        )

        for match in CLASS_RE.finditer(text):
            cls, base_cls = match.group(1), match.group(2)

            if base_cls in WIDGET_BASE_CLASSES and not can_define_widgets:
                errors.append(
                    f"{rel_str}: widget '{cls}' (extends {base_cls}) fuera de presentation/, core/widgets/ o app/."
                )

            if base_cls == "Table" and not can_use_sql:
                errors.append(
                    f"{rel_str}: tabla Drift '{cls}' (extends Table) solo puede ubicarse en core/database/ o data/."
                )

            if cls.endswith("Dao") or cls.endswith("RepositoryImpl"):
                if not (zone == "feature" and layer == "data"):
                    errors.append(f"{rel_str}: clase de persistencia '{cls}' debe ubicarse en features/<modulo>/data/.")

            if cls.endswith("Screen") or cls.endswith("Page"):
                if not (zone == "feature" and layer == "presentation"):
                    errors.append(
                        f"{rel_str}: pantalla '{cls}' debe ubicarse en features/<modulo>/presentation/."
                    )

            if cls.endswith("UseCase"):
                if not (zone == "feature" and layer == "domain"):
                    errors.append(f"{rel_str}: caso de uso '{cls}' debe ubicarse en features/<modulo>/domain/.")

    return errors


def main(argv: list[str]) -> int:
    root = Path(argv[1]) if len(argv) > 1 else Path("lib")
    if not root.exists():
        print("check_placement: sin carpeta lib/ todavía (control listo).")
        return 0
    errors = check_placement(root)
    if errors:
        for err in errors:
            print(f"ERROR ubicación: {err}", file=sys.stderr)
        return 1
    print(f"check_placement: OK ({root}).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
