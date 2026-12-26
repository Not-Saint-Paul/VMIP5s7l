#!/usr/bin/env bash
set -euo pipefail

: "${RUNNER_TEMP:?Требуется GitHub Actions runner}"
: "${GITHUB_PATH:?Требуется GitHub Actions runner}"
version=2.1.21
compiler_dir="$RUNNER_TEMP/kotlin-$version"

if [[ ! -x "$compiler_dir/kotlinc/bin/kotlinc" ]]; then
  stage="$(mktemp -d "$RUNNER_TEMP/.kotlin.XXXXXX")"
  trap 'rm -rf -- "$stage"' EXIT
  curl --proto '=https' --proto-redir '=https' --fail --silent --show-error --location --retry 2 -o "$stage/compiler.zip" \
    "https://github.com/JetBrains/kotlin/releases/download/v$version/kotlin-compiler-$version.zip"
  unzip -q "$stage/compiler.zip" -d "$stage"
  mkdir -p "$compiler_dir"
  mv -- "$stage/kotlinc" "$compiler_dir/"
fi

printf '%s\n' "$compiler_dir/kotlinc/bin" >> "$GITHUB_PATH"
