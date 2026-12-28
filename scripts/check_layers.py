#!/usr/bin/env python3
"""Control 1: Comprueba dependencias e importaciones permitidas entre capas en lib/."""

from __future__ import annotations

import re
import sys
from pathlib import Path

PACKAGE_PREFIX = "package:negocios_jm/"
IMPORT_RE = re.compile(r"""^\s*(?:import|export)\s+['"]([^'"]+)['"]""", re.MULTILINE)

DOMAIN_FORBIDDEN_PACKAGES = (
    "package:flutter/",
    "package:flutter_riverpod/",
    "package:riverpod/",
    "package:drift/",
    "package:sqlite3",
    "package:path_provider/",
    "package:fl_chart/",
    "dart:io",
    "dart:ui",
)

DATA_FORBIDDEN_PACKAGES = (
    "package:flutter/material.dart",
    "package:flutter/widgets.dart",
    "package:flutter/cupertino.dart",
    "package:fl_chart/",
)

PRESENTATION_FORBIDDEN_PACKAGES = (
    "package:drift/",
    "package:sqlite3",
)

OFFLINE_FORBIDDEN_PACKAGES = (
    "package:http/",
    "package:dio/",
    "package:web_socket_channel/",
)


def classify_path(rel_parts: tuple[str, ...]) -> tuple[str, str | None, str | None]:
    """Devuelve (zona, subzona_o_feature, capa) para una ruta relativa dentro de lib/."""
    if not rel_parts:
        return ("root", None, None)
    top = rel_parts[0]
    if top == "core":
        sub = rel_parts[1] if len(rel_parts) >= 2 else None
        return ("core", sub, None)
    if top == "app":
        sub = rel_parts[1] if len(rel_parts) >= 2 else None
        return ("app", sub, None)
    if top == "features" and len(rel_parts) >= 3:
        return ("feature", rel_parts[1], rel_parts[2])
    return ("other", None, None)


def resolve_internal_import(
    file_path: Path, lib_root: Path, uri: str
) -> tuple[str, str | None, str | None] | None:
    if uri.startswith(PACKAGE_PREFIX):
        rel = uri[len(PACKAGE_PREFIX) :]
        return classify_path(Path(rel).parts)
    if uri.startswith("package:") or uri.startswith("dart:"):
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
        if dart_file.name.endswith(".g.dart"):
            continue
        rel_parts = dart_file.relative_to(lib_root).parts
        zone, sub_or_feature, layer = classify_path(rel_parts)
        rel_str = dart_file.as_posix()
        text = dart_file.read_text(encoding="utf-8")

        for match in IMPORT_RE.finditer(text):
            uri = match.group(1)

            if any(uri.startswith(pkg) for pkg in OFFLINE_FORBIDDEN_PACKAGES):
                errors.append(f"{rel_str}: paquete de red prohibido en app 100% offline ({uri}).")
                continue

            if zone == "feature" and layer == "domain":
                if any(uri.startswith(pkg) for pkg in DOMAIN_FORBIDDEN_PACKAGES):
                    errors.append(f"{rel_str}: domain debe ser Dart puro; importación prohibida ({uri}).")
                    continue

            if zone == "feature" and layer == "data":
                if any(uri.startswith(pkg) for pkg in DATA_FORBIDDEN_PACKAGES):
                    errors.append(f"{rel_str}: data no puede importar paquetes de UI ({uri}).")
                    continue

            if zone == "feature" and layer == "presentation":
                if any(uri.startswith(pkg) for pkg in PRESENTATION_FORBIDDEN_PACKAGES):
                    errors.append(f"{rel_str}: presentation no puede importar persistencia SQLite/Drift ({uri}).")
                    continue

            target = resolve_internal_import(dart_file, lib_root, uri)
            if target is None:
                continue
            t_zone, t_sub_or_feature, t_layer = target

            if zone == "feature" and layer == "domain":
                if t_zone == "feature" and t_layer in {"data", "presentation"}:
                    errors.append(f"{rel_str}: domain no puede importar {t_layer} ({uri}).")
                elif t_zone == "app":
                    errors.append(f"{rel_str}: domain no puede importar app ({uri}).")
                elif t_zone == "core" and t_sub_or_feature in {"database", "widgets"}:
                    errors.append(f"{rel_str}: domain no puede importar core/{t_sub_or_feature} ({uri}).")

            elif zone == "feature" and layer == "data":
                if t_zone == "feature" and t_layer == "presentation":
                    errors.append(f"{rel_str}: data no puede importar presentation ({uri}).")
                elif t_zone == "feature" and t_layer == "data" and t_sub_or_feature != sub_or_feature:
                    errors.append(
                        f"{rel_str}: data de '{sub_or_feature}' no puede acoplarse a data de '{t_sub_or_feature}' ({uri})."
                    )
                elif t_zone == "app":
                    errors.append(f"{rel_str}: data no puede importar app ({uri}).")
                elif t_zone == "core" and t_sub_or_feature == "widgets":
                    errors.append(f"{rel_str}: data no puede importar core/widgets ({uri}).")

            elif zone == "feature" and layer == "presentation":
                if t_zone == "feature" and t_layer == "data":
                    errors.append(f"{rel_str}: presentation no puede importar data directamente ({uri}).")
                elif t_zone == "app":
                    errors.append(f"{rel_str}: presentation no puede importar app ({uri}).")
                elif t_zone == "core" and t_sub_or_feature == "database":
                    errors.append(f"{rel_str}: presentation no puede importar core/database ({uri}).")

            elif zone == "core":
                if t_zone in {"feature", "app"}:
                    errors.append(f"{rel_str}: core no puede importar {t_zone} ({uri}).")
                elif sub_or_feature in {"errors", "utils"} and t_zone == "core" and t_sub_or_feature in {
                    "database",
                    "widgets",
                }:
                    errors.append(
                        f"{rel_str}: core/{sub_or_feature} no puede importar core/{t_sub_or_feature} ({uri})."
                    )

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
