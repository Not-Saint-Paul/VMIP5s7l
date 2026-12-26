#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
: "${GITHUB_OUTPUT:?Требуется GitHub Actions runner}"
: "${GITHUB_SHA:?Требуется SHA проверенного коммита}"
: "${DOCKERHUB_IMAGE:?Задайте DOCKERHUB_IMAGE в Repository variables}"

if [[ ! "$DOCKERHUB_IMAGE" =~ ^[a-z0-9][a-z0-9_-]*/[a-z0-9][a-z0-9._-]*$ ]]; then
  printf 'DOCKERHUB_IMAGE должен содержать публичное имя образа OWNER/REPOSITORY.\n' >&2
  exit 1
fi
if [[ ! "$GITHUB_SHA" =~ ^[0-9a-f]{40}$ ]]; then
  printf 'Ожидался полный Git SHA текущего коммита.\n' >&2
  exit 1
fi
if [[ "$(git rev-parse HEAD)" != "$GITHUB_SHA" ]]; then
  printf 'Рабочая копия отличается от коммита CD.\n' >&2
  exit 1
fi

bash ./scripts/fat-jar.sh
tag="sha-$GITHUB_SHA"
printf 'tag=%s\nimage=%s:%s\n' "$tag" "$DOCKERHUB_IMAGE" "$tag" >> "$GITHUB_OUTPUT"
