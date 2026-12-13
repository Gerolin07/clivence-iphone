#!/usr/bin/env bash
# Grava num ficheiro local o que o Claude precisa de saber do PR: o título, a
# descrição, os ficheiros mudados e o roteiro da tarefa (docs/tasks). Corre com
# o CLIVENCE_TOKEN antes do Claude, que assim não precisa de token nenhum: a
# ação do Claude põe no GH_TOKEN o token deste repositório público, que não lê
# o repositório privado. O ficheiro fica só no Mac da execução: não entra neste
# repositório, no registo nem nos resultados.
set -euo pipefail
: "${PR:?}" "${CLIVENCE_REPO:?}" "${GH_TOKEN:?}"

pasta="contexto"
saida="$pasta/pr.md"
mkdir -p "$pasta"

pr_json=$(gh api "repos/$CLIVENCE_REPO/pulls/$PR")
sha=$(jq -r .head.sha <<<"$pr_json")
titulo=$(jq -r .title <<<"$pr_json")
corpo=$(jq -r '.body // ""' <<<"$pr_json")
ficheiros=$(gh api --paginate "repos/$CLIVENCE_REPO/pulls/$PR/files?per_page=100" --jq '.[].filename')

# Os roteiros: os citados na descrição, os mudados no PR e os da tarefa do
# título («Tarefa 029, Parte E» dá docs/tasks/029-*.md).
numero=$(grep -oiE 'tarefas? [0-9]{3}' <<<"$titulo" | grep -oE '[0-9]{3}' | head -1 || true)
roteiros=$(
  {
    grep -oE 'docs/tasks/[A-Za-z0-9._/-]+\.md' <<<"$corpo" || true
    grep -E '^docs/tasks/.+\.md$' <<<"$ficheiros" || true
    if [ -n "$numero" ]; then
      gh api "repos/$CLIVENCE_REPO/contents/docs/tasks?ref=$sha" --jq '.[].path' |
        grep -E "^docs/tasks/$numero-" || true
    fi
  } | sort -u
)

{
  echo "# PR #$PR: $titulo"
  echo
  echo "## Descrição"
  echo
  echo "$corpo"
  echo
  echo "## Ficheiros mudados"
  echo
  sed 's/^/- /' <<<"$ficheiros"
  while IFS= read -r roteiro; do
    [ -z "$roteiro" ] && continue
    echo
    echo "## Roteiro: $roteiro"
    echo
    gh api -H "Accept: application/vnd.github.raw" "repos/$CLIVENCE_REPO/contents/$roteiro?ref=$sha" ||
      echo "(Não consegui ler este roteiro.)"
  done <<<"$roteiros"
} >"$saida"

quantos=$(grep -c . <<<"$roteiros" || true)
echo "Contexto do PR $PR gravado: $(wc -l <"$saida") linhas, $quantos roteiro(s)."
