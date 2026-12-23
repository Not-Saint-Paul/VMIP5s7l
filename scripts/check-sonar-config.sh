#!/usr/bin/env bash
set -euo pipefail

: "${SONAR_TOKEN:?Добавьте SONAR_TOKEN в Repository secrets}"
: "${SONAR_ORGANIZATION:?Добавьте SONAR_ORGANIZATION в Repository variables}"
: "${SONAR_PROJECT_KEY:?Добавьте SONAR_PROJECT_KEY в Repository variables}"
if [[ ! "$SONAR_ORGANIZATION" =~ ^[A-Za-z0-9_.-]+$ || ! "$SONAR_PROJECT_KEY" =~ ^[A-Za-z0-9_.:-]+$ ]]; then
  printf 'Проверьте ключи организации и проекта SonarCloud.\n' >&2
  exit 1
fi
