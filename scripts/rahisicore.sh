#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

COMMAND="${1:-help}"

case "$COMMAND" in
  status)
    echo "=== RAHISICORE PROJECT STATUS ==="
    echo "Location: $ROOT"
    echo "Branch: $(git branch --show-current)"
    echo
    echo "Latest commit:"
    git log -1 --oneline
    echo
    echo "Git changes:"
    git status --short
    echo
    echo "=== NEXT TASK ==="
    sed -n '/^NEXT TASK:/,/^## COMPLETION POLICY/p' docs/MASTER_PLAN.md
    ;;

  next)
    sed -n '/^## CURRENT POSITION/,$p' docs/MASTER_PLAN.md
    ;;

  plan)
    cat docs/MASTER_PLAN.md
    ;;

  tree)
    echo "=== PROJECT FILES ==="
    find lib docs scripts -maxdepth 4 -type f | sort
    ;;

  check)
    echo "=== FLUTTER ANALYSIS ==="
    flutter analyze
    echo
    echo "=== FLUTTER TESTS ==="
    flutter test
    ;;

  doctor)
    flutter doctor -v
    ;;

  log)
    echo "=== RECENT WORK LOG ==="
    cat docs/WORK_LOG.md
    ;;

  help|*)
    echo "RahisiCore project helper"
    echo
    echo "./scripts/rahisicore.sh status  - Project status and next task"
    echo "./scripts/rahisicore.sh next    - Current development position"
    echo "./scripts/rahisicore.sh plan    - Full master plan"
    echo "./scripts/rahisicore.sh tree    - Project file structure"
    echo "./scripts/rahisicore.sh check   - Flutter analysis and tests"
    echo "./scripts/rahisicore.sh doctor  - Flutter environment"
    echo "./scripts/rahisicore.sh log     - Development work log"
    ;;
esac
