#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
[[ -z $(git status --porcelain) ]] || { echo 'Repositorio com alteracoes locais; revise antes de atualizar'; exit 1; }
git pull --ff-only
echo "Commit: $(git rev-parse HEAD)"
echo "Versao: $(cat VERSION)"
bash install.sh "$@"
