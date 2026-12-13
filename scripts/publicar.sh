#!/usr/bin/env bash
# Guarda as capturas e o relatório num repositório privado só para isso
# (RESULTADOS_REPO, com um token que só escreve lá) e deixa o relatório como
# comentário no PR, com as imagens. O token do Clivence só lê e comenta: não
# pode escrever no código. Nada disto fica neste repositório público.
set -euo pipefail
: "${PR:?}" "${CLIVENCE_REPO:?}" "${GH_TOKEN:?}" "${TAMANHO:?}"
: "${RESULTADOS_REPO:?}" "${RESULTADOS_TOKEN:?}"

origem="resultados"
pasta="pr-$PR/$GITHUB_RUN_ID-$TAMANHO"
ramo="main"
trabalho="$RUNNER_TEMP/iphone-resultados"
remoto="https://x-access-token:$RESULTADOS_TOKEN@github.com/$RESULTADOS_REPO.git"

mkdir -p "$origem"
if [ ! -s "$origem/relatorio.md" ]; then
  echo "O teste parou antes do relatório. Ver o registo da execução $GITHUB_RUN_ID do repositório de teste." >"$origem/relatorio.md"
fi

if git clone --quiet --depth 1 --branch "$ramo" "$remoto" "$trabalho" 2>/dev/null; then
  :
else
  rm -rf "$trabalho"
  git init --quiet "$trabalho"
  git -C "$trabalho" checkout --quiet --orphan "$ramo"
  git -C "$trabalho" remote add origin "$remoto"
  echo "# Testes no iPhone simulado: capturas e relatórios, um diretório por PR." >"$trabalho/README.md"
fi

mkdir -p "$trabalho/$pasta"
cp "$origem"/*.md "$trabalho/$pasta/"
cp "$origem"/*.png "$trabalho/$pasta/" 2>/dev/null || true
cp "$origem"/*.mp4 "$trabalho/$pasta/" 2>/dev/null || true

git -C "$trabalho" config user.name "Teste no iPhone"
git -C "$trabalho" config user.email "iphone-test@users.noreply.github.com"
git -C "$trabalho" add -A
git -C "$trabalho" commit --quiet -m "iPhone: PR $PR, $TAMANHO, run $GITHUB_RUN_ID"

for _ in 1 2 3 4 5; do
  if git -C "$trabalho" push --quiet origin "$ramo"; then
    break
  fi
  git -C "$trabalho" pull --quiet --rebase origin "$ramo"
done

base="https://github.com/$RESULTADOS_REPO/blob/$ramo/$pasta"
corpo="$RUNNER_TEMP/comentario.md"
{
  echo "### Teste no iPhone simulado: ${IPHONE:-?}, iOS ${IOS:-?} ($TAMANHO)"
  echo
  sed -E "s#\]\(\./([^)]+\.png)\)#](${base}/\1?raw=true)#g; s#\]\(\./([^)]+)\)#](${base}/\1)#g" "$origem/relatorio.md"
  echo
  echo "_Simulador do iOS num Mac do GitHub; não substitui um iPhone físico no desempenho nem no toque. Execução $GITHUB_RUN_ID._"
} >"$corpo"

gh pr comment "$PR" --repo "$CLIVENCE_REPO" --body-file "$corpo"
echo "Relatório publicado no PR $PR."
