#!/usr/bin/env python3
"""Control 2: Comprueba ubicación y responsabilidades de archivos y clases en lib/."""

from __future__ import annotations

import re
import sys
from pathlib import Path

ALLOWED_TOP = {"app", "core", "features", "main.dart"}
ALLOWED_FEATURE_LAYERS = {"domain", "data", "presentation"}
MAX_LIB_FILE_LINES = 350
CLASS_RE = re.compile(r"^\s*(?:abstract\s+)?(?:final\s+)?(?:base\s+)?(?:sealed\s+)?class\s+(\w+)", re.MULTILINE)


def check_placement(lib_root: Path) -> list[str]:
    if not lib_root.exists():
        return []

    errors: list[str] = []

    for entry in sorted(lib_root.iterdir()):
        if entry.name not in ALLOWED_TOP:
            errors.append(f"{entry.as_posix()}: entrada no permitida en la raíz de lib/ (permitidas: app, core, features, main.dart).")

    features_dir = lib_root / "features"
    if features_dir.exists():
        for feature_dir in sorted(features_dir.iterdir()):
            if not feature_dir.is_dir():
                errors.append(f"{feature_dir.as_posix()}: los archivos en lib/features/ deben estar dentro de un módulo.")
                continue
            for sub in sorted(feature_dir.iterdir()):
                if not sub.is_dir() or sub.name not in ALLOWED_FEATURE_LAYERS:
                    errors.append(
                        f"{sub.as_posix()}: en lib/features/{feature_dir.name}/ solo se permiten domain/, data/ y presentation/."
                    )

    for dart_file in sorted(lib_root.rglob("*.dart")):
        rel_parts = dart_file.relative_to(lib_root).parts
        rel_str = dart_file.as_posix()

        if dart_file.name.endswith("_test.dart"):
            errors.append(f"{rel_str}: los archivos de prueba (*_test.dart) deben vivir en test/, no en lib/.")

        text = dart_file.read_text(encoding="utf-8")
        line_count = len(text.splitlines())
        if not dart_file.name.endswith(".g.dart") and line_count > MAX_LIB_FILE_LINES:
            errors.append(
                f"{rel_str}: tiene {line_count} líneas (máximo permitido {MAX_LIB_FILE_LINES}); divide responsabilidades."
            )

        if len(rel_parts) >= 3 and rel_parts[0] == "features":
            layer = rel_parts[2]
            for match in CLASS_RE.finditer(text):
                cls = match.group(1)
                if layer != "data" and (cls.endswith("Dao") or cls.endswith("Table") or cls.endswith("RepositoryImpl")):
                    errors.append(f"{rel_str}: clase de persistencia '{cls}' debe ubicarse en data/.")
                if layer != "presentation" and (cls.endswith("Screen") or cls.endswith("Page") or cls.endswith("Widget")):
                    errors.append(f"{rel_str}: clase de interfaz '{cls}' debe ubicarse en presentation/.")
                if layer != "domain" and cls.endswith("UseCase"):
                    errors.append(f"{rel_str}: caso de uso '{cls}' debe ubicarse en domain/.")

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
