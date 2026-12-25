#!/usr/bin/env python3
"""Control 1: Comprueba dependencias e importaciones permitidas entre capas en lib/."""

from __future__ import annotations

import re
import sys
from pathlib import Path

IMPORT_RE = re.compile(r"""^\s*(?:import|export)\s+['"]([^'"]+)['"]""", re.MULTILINE)


def classify_path(rel_parts: tuple[str, ...]) -> tuple[str, str | None, str | None]:
    """Devuelve (zona, feature, capa) para una ruta relativa dentro de lib/."""
    if not rel_parts:
        return ("root", None, None)
    top = rel_parts[0]
    if top == "core":
        return ("core", None, None)
    if top == "app":
        return ("app", None, None)
    if top == "features" and len(rel_parts) >= 3:
        feature = rel_parts[1]
        layer = rel_parts[2]
        return ("feature", feature, layer)
    return ("other", None, None)


def resolve_import_target(file_path: Path, lib_root: Path, uri: str) -> tuple[str, str | None, str | None] | None:
    if uri.startswith("package:"):
        # Ignora paquetes externos aquí; los prohibidos para domain se comprueban aparte.
        parts = uri.split("/", 1)
        if len(parts) == 2 and parts[0] != "package:flutter" and parts[0] != "package:drift":
            candidate = lib_root / parts[1]
            if candidate.exists() or "/" in parts[1]:
                target_rel = Path(parts[1]).parts
                return classify_path(target_rel)
        return None
    if uri.startswith("dart:"):
        return None
    target = (file_path.parent / uri).resolve()
    try:
        target_rel = target.relative_to(lib_root.resolve()).parts
    except ValueError:
        return None
    return classify_path(target_rel)


def check_lib(lib_root: Path) -> list[str]:
    if not lib_root.exists():
        return []

    errors: list[str] = []
    for dart_file in sorted(lib_root.rglob("*.dart")):
        rel_parts = dart_file.relative_to(lib_root).parts
        zone, _feature, layer = classify_path(rel_parts)
        rel_str = dart_file.as_posix()
        text = dart_file.read_text(encoding="utf-8")

        for match in IMPORT_RE.finditer(text):
            uri = match.group(1)

            # Regla: domain es Dart puro (sin Flutter ni Drift).
            if zone == "feature" and layer == "domain":
                if uri.startswith("package:flutter/") or uri.startswith("package:flutter_riverpod/"):
                    errors.append(f"{rel_str}: domain no puede importar Flutter/Riverpod ({uri}).")
                    continue
                if uri.startswith("package:drift/"):
                    errors.append(f"{rel_str}: domain no puede importar Drift ({uri}).")
                    continue

            target = resolve_import_target(dart_file, lib_root, uri)
            if target is None:
                continue
            t_zone, _t_feature, t_layer = target

            if zone == "feature" and layer == "domain":
                if t_zone == "feature" and t_layer in {"data", "presentation"}:
                    errors.append(f"{rel_str}: domain no puede importar {t_layer} ({uri}).")
                elif t_zone == "app":
                    errors.append(f"{rel_str}: domain no puede importar app ({uri}).")
                elif t_zone == "core" and ("core/database/" in uri or uri.startswith("../../../core/database/")):
                    errors.append(f"{rel_str}: domain no puede importar core/database ({uri}).")
            elif zone == "feature" and layer == "data":
                if t_zone == "feature" and t_layer == "presentation":
                    errors.append(f"{rel_str}: data no puede importar presentation ({uri}).")
                elif t_zone == "app":
                    errors.append(f"{rel_str}: data no puede importar app ({uri}).")
            elif zone == "feature" and layer == "presentation":
                if t_zone == "feature" and t_layer == "data":
                    errors.append(f"{rel_str}: presentation no puede importar data directamente ({uri}).")
                elif t_zone == "app":
                    errors.append(f"{rel_str}: presentation no puede importar app ({uri}).")
            elif zone == "core":
                if t_zone in {"feature", "app"}:
                    errors.append(f"{rel_str}: core no puede importar {t_zone} ({uri}).")

    return errors


def main(argv: list[str]) -> int:
    root = Path(argv[1]) if len(argv) > 1 else Path("lib")
    if not root.exists():
        print("check_layers: sin carpeta lib/ todavía (control listo).")
        return 0
    errors = check_lib(root)
    if errors:
        for err in errors:
            print(f"ERROR capa: {err}", file=sys.stderr)
        return 1
    print(f"check_layers: OK ({root}).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
