#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

case "${1:-help}" in
  format)
    dart format lib test
    ;;
  analyze)
    flutter analyze
    ;;
  test)
    flutter test
    ;;
  check)
    dart format --output=none --set-exit-if-changed lib test
    flutter analyze
    flutter test
    ;;
  run)
    flutter run
    ;;
  android)
    flutter devices
    flutter run -d emulator-5554
    ;;
  web)
    flutter run -d web-server --web-hostname 0.0.0.0
    ;;
  doctor)
    flutter doctor -v
    ;;
  status)
    git status --short
    ;;
  help|*)
    echo "RahisiCore development commands:"
    echo "./scripts/dev.sh format"
    echo "./scripts/dev.sh analyze"
    echo "./scripts/dev.sh test"
    echo "./scripts/dev.sh check"
    echo "./scripts/dev.sh run"
    echo "./scripts/dev.sh android"
    echo "./scripts/dev.sh web"
    echo "./scripts/dev.sh doctor"
    echo "./scripts/dev.sh status"
    ;;
esac
