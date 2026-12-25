#!/usr/bin/env bash
# Ambos verificadores buscan desde la raíz y omiten los mismos entornos y cachés.
first_project_file() {
  find . -type d \( -name .git -o -name node_modules -o -name .venv -o -name venv \
    -o -name __pycache__ -o -name .pytest_cache -o -name .mypy_cache -o -name .ruff_cache \) -prune -o \
    -type f "$@" -print -quit
}

first_source() {
  first_project_file ! -name .gitkeep ! -name .gitignore ! -name .gitattributes ! -name .git \
    ! -name '*.md' ! -name '*.txt' ! -name '*.lock' \
    ! -name '*.json' ! -name '*.toml' ! -name '*.yml' ! -name '*.yaml' \
    ! -path './.githooks/pre-commit' ! -path './scripts/verify.sh' ! -path './scripts/security-scan.sh' \
    ! -path './scripts/project-files.sh' ! -path './scripts/verify_cuts.py' ! -path './tests/harness/test_cuts.py' "$@"
}
