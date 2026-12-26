#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
agent=lib/jacocoagent-0.8.13.jar
cli=lib/jacococli-0.8.13.jar
if [[ ! -f "$agent" || ! -f "$cli" ]]; then
  printf 'Для отчёта покрытия нужны JAR JaCoCo в lib/.\n' >&2
  exit 1
fi

mkdir -p out
stage="$(mktemp -d out/.coverage.XXXXXX)"
trap 'rm -rf -- "$stage"' EXIT
mkdir -p "$stage/classes"

# Все процессы тестов дописывают данные в один отчёт; агент инструментирует только код проекта.
LAB_JACOCO_AGENT_OPTION="-javaagent:$agent=destfile=$stage/jacoco.exec,includes=lab1.*" bash ./scripts/test.sh

# JaCoCo сверяет классы с тем же JAR, который выполнялся при тестировании.
app_jar="$PWD/out/app.jar"
(
  cd "$stage/classes"
  jar xf "$app_jar" lab1
)
java -jar "$cli" report "$stage/jacoco.exec" \
  --classfiles "$stage/classes" --sourcefiles src/main/kotlin --xml "$stage/jacoco.xml"

mkdir -p out/coverage
rm -rf -- out/coverage/classes
mv -- "$stage/classes" "$stage/jacoco.xml" out/coverage/
printf 'Отчёт покрытия: out/coverage/jacoco.xml\n'
