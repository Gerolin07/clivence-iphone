#!/usr/bin/env bash
# Encontra o endereço do ambiente do PR na Railway sem o escrever no registo:
# primeiro pela verificação «clivence-preview - web» do último commit (a Railway
# escreve lá o endereço quando o build passa), depois pelas implantações do
# GitHub e pelos comentários do PR.
set -euo pipefail
: "${PR:?}" "${CLIVENCE_REPO:?}" "${GH_TOKEN:?}"

sha=$(gh api "repos/$CLIVENCE_REPO/pulls/$PR" --jq .head.sha)
url=""

host=$(gh api "repos/$CLIVENCE_REPO/commits/$sha/statuses?per_page=100" \
  --jq '[.[] | select(.context == "clivence-preview - web" and .state == "success") | .description][0] // empty' |
  grep -oE '[a-z0-9.-]+\.up\.railway\.app' | head -1 || true)
if [ -n "$host" ]; then
  url="https://$host"
fi

if [ -z "$url" ]; then
  deployments=$(gh api "repos/$CLIVENCE_REPO/deployments?sha=$sha&per_page=20" --jq '.[].statuses_url' 2>/dev/null || true)
  for statuses in $deployments; do
    candidate=$(gh api "${statuses#https://api.github.com/}" --jq '.[0].environment_url // empty' 2>/dev/null || true)
    if [[ "$candidate" == https://* ]]; then
      url="$candidate"
      break
    fi
  done
fi

if [ -z "$url" ]; then
  url=$(gh api "repos/$CLIVENCE_REPO/issues/$PR/comments?per_page=100" --jq '.[].body' 2>/dev/null |
    grep -oE 'https://[a-z0-9.-]+\.up\.railway\.app' | tail -1 || true)
fi

if [ -z "$url" ]; then
  echo "Não encontrei o endereço do ambiente do PR $PR."
  exit 1
fi

url="${url%/}"
echo "::add-mask::$url"
echo "::add-mask::${url#https://}"
echo "URL=$url" >>"$GITHUB_ENV"
echo "Endereço do PR $PR encontrado."
