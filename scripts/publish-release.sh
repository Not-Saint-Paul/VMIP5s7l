#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
: "${IMAGE_REF:?Не задан проверенный тег образа}"
: "${RELEASE_TAG:?Не задан тег релиза}"
: "${GITHUB_SHA:?Не задан публикуемый коммит}"
: "${GITHUB_REPOSITORY:?Не задан репозиторий GitHub}"
: "${GH_TOKEN:?Требуется GITHUB_TOKEN с contents: write}"
: "${DOCKERHUB_USERNAME:?Добавьте DOCKERHUB_USERNAME в Repository secrets}"
: "${DOCKERHUB_TOKEN:?Добавьте DOCKERHUB_TOKEN в Repository secrets}"

if [[ "$RELEASE_TAG" != "sha-$GITHUB_SHA" || "${IMAGE_REF##*:}" != "$RELEASE_TAG" ]]; then
  printf 'Теги образа и релиза должны обозначать проверенный коммит.\n' >&2
  exit 1
fi
if [[ "$(docker image inspect --format '{{ index .Config.Labels "org.opencontainers.image.revision" }}' "$IMAGE_REF")" != "$GITHUB_SHA" ]]; then
  printf 'Локальный образ собран для другого коммита.\n' >&2
  exit 1
fi

gh api "repos/$GITHUB_REPOSITORY" --jq '.full_name' >/dev/null
existing_sha="$(gh api "repos/$GITHUB_REPOSITORY/git/ref/tags/$RELEASE_TAG" --jq '.object.sha' 2>/dev/null || true)"
if [[ -n "$existing_sha" && "$existing_sha" != "$GITHUB_SHA" ]]; then
  printf 'Тег GitHub уже указывает на другой коммит.\n' >&2
  exit 1
fi
draft="$(gh release view "$RELEASE_TAG" --repo "$GITHUB_REPOSITORY" --json isDraft --jq '.isDraft' 2>/dev/null || true)"
if [[ "$draft" == false ]]; then
  gh release view "$RELEASE_TAG" --repo "$GITHUB_REPOSITORY" --json url --jq '.url'
  exit 0
fi

stage="$(mktemp -d)"
trap 'rm -rf -- "$stage"' EXIT
export DOCKER_CONFIG="$stage/docker"
mkdir -p "$DOCKER_CONFIG"
printf '%s\n' "$DOCKERHUB_TOKEN" | docker login --username "$DOCKERHUB_USERNAME" --password-stdin
docker push "$IMAGE_REF" | tee "$stage/push.log"

digest="$(awk '/digest: sha256:/ {for (i = 1; i < NF; i++) if ($i == "digest:") print $(i + 1)}' "$stage/push.log" | tail -n 1)"
if [[ ! "$digest" =~ ^sha256:[0-9a-f]{64}$ ]]; then
  printf 'Docker Hub не вернул digest опубликованного образа.\n' >&2
  exit 1
fi

image_name="${IMAGE_REF%:*}"
{
  printf 'Commit: `%s`\n\n' "$GITHUB_SHA"
  printf '[Docker Hub](https://hub.docker.com/r/%s/tags?name=%s)\n\n' "$image_name" "$RELEASE_TAG"
  printf 'Image: `%s`\n\nDigest: `%s`\n\n' "$IMAGE_REF" "$digest"
  printf 'Assets: `app-all.jar` and `init.sql`.\n\n'
  printf '[Included H2 driver source](https://github.com/h2database/h2database/tree/version-2.4.240)\n'
} > "$stage/notes.md"

if [[ "$draft" == true ]]; then
  gh release upload "$RELEASE_TAG" --repo "$GITHUB_REPOSITORY" --clobber out/app-all.jar scripts/init.sql
else
  gh release create "$RELEASE_TAG" out/app-all.jar scripts/init.sql \
    --repo "$GITHUB_REPOSITORY" --target "$GITHUB_SHA" --draft \
    --title "Access control $RELEASE_TAG" --notes-file "$stage/notes.md"
fi
gh release edit "$RELEASE_TAG" --repo "$GITHUB_REPOSITORY" --notes-file "$stage/notes.md" --draft=false
release_url="$(gh release view "$RELEASE_TAG" --repo "$GITHUB_REPOSITORY" --json url --jq '.url')"
printf 'Release %s\nImage %s@%s\n' "$release_url" "$image_name" "$digest"
if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
  {
    printf '[GitHub Release](%s)\n\n' "$release_url"
    cat "$stage/notes.md"
  } >> "$GITHUB_STEP_SUMMARY"
fi
