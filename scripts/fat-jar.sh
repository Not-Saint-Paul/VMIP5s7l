#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

app_jar="$PWD/out/app.jar"
driver_jar="$PWD/lib/h2-2.4.240.jar"
if [[ ! -f "$app_jar" || ! -f "$driver_jar" ]]; then
  printf 'Сначала соберите приложение командой bash ./scripts/build.sh.\n' >&2
  exit 1
fi

stage="$(mktemp -d out/.fat-jar.XXXXXX)"
trap 'rm -rf -- "$stage"' EXIT
mkdir -p "$stage/classes"
(
  cd "$stage/classes"
  jar xf "$app_jar"
  jar xf "$driver_jar"
  rm -f -- module-info.class META-INF/versions/*/module-info.class \
    META-INF/MANIFEST.MF META-INF/*.SF META-INF/*.RSA META-INF/*.DSA META-INF/*.EC
)

cp lib/LICENSE-H2-MPL-2.0.txt "$stage/classes/META-INF/LICENSE-H2-MPL-2.0.txt"
printf 'Main-Class: lab1.MainKt\nMulti-Release: true\n\n' > "$stage/manifest.mf"
jar cfm "$stage/app-all.jar" "$stage/manifest.mf" -C "$stage/classes" .
mv -f -- "$stage/app-all.jar" out/app-all.jar
printf 'Самодостаточный JAR собран: out/app-all.jar\n'
