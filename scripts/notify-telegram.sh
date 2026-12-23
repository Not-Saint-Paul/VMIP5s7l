#!/usr/bin/env bash
set -euo pipefail

: "${TELEGRAM_BOT_TOKEN:?Добавьте TELEGRAM_BOT_TOKEN в Repository secrets}"
: "${TELEGRAM_CHAT_ID:?Добавьте TELEGRAM_CHAT_ID в Repository secrets}"
: "${WORKFLOW_RESULT:?Требуется результат предыдущего задания}"
: "${GITHUB_SERVER_URL:?Требуется GitHub Actions runner}"
: "${GITHUB_REPOSITORY:?Требуется GitHub Actions runner}"
: "${GITHUB_RUN_ID:?Требуется GitHub Actions runner}"

case "$WORKFLOW_RESULT" in
  success) status='успешно' ;;
  failure) status='ошибка' ;;
  cancelled) status='отменено' ;;
  *) status="$WORKFLOW_RESULT" ;;
esac
run_url="$GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID"
message="$(printf '%s — %s\n%s\n%s' "${GITHUB_WORKFLOW:-GitHub Actions}" "$status" "$GITHUB_REPOSITORY" "$run_url")"
response="$(mktemp)"
trap 'rm -f -- "$response"' EXIT

curl --fail --silent --show-error --connect-timeout 5 --max-time 20 \
  --request POST --data-urlencode "chat_id=$TELEGRAM_CHAT_ID" \
  --data-urlencode "text=$message" --output "$response" \
  "https://api.telegram.org/bot$TELEGRAM_BOT_TOKEN/sendMessage"
jq -e '.ok == true' "$response" >/dev/null
