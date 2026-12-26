#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 || -z "$1" ]]; then
  printf 'Использование: %s ИМЯ_ОБРАЗА\n' "$0" >&2
  exit 2
fi
image="$1"
stage="$(mktemp -d)"
trap 'rm -rf -- "$stage"' EXIT

check() {
  local expected="$1"
  local scenario="$2"
  local actual=0
  shift 2

  docker run --rm --network none "$image" "$@" >"$stage/stdout" 2>"$stage/stderr" || actual=$?
  if [[ "$actual" -ne "$expected" ]]; then
    printf 'FAIL %s (код %s, ожидался %s)\n' "$scenario" "$actual" "$expected" >&2
    cat "$stage/stdout" "$stage/stderr" >&2
    return 1
  fi
  if [[ "$expected" -eq 1 ]]; then
    grep -q '^Использование:' "$stage/stdout"
  else
    [[ ! -s "$stage/stdout" ]]
  fi
  [[ ! -s "$stage/stderr" ]]
  printf 'OK %s (код %s)\n' "$scenario" "$actual"
}

check 0 'разрешённое чтение' --login alice --password qwerty --action read --resource A.B.C --volume 10
check 5 'отказ в записи' --login bob --password 12345 --action write --resource A.B.C --volume 10
check 1 'справка' --help
