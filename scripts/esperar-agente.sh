#!/usr/bin/env bash
# Espera que o agente do mobilecli no iPhone responda, até um máximo de
# segundos (60 por omissão), e diz quanto tempo levou. Um agente acabado de
# instalar pode recusar a ligação durante algum tempo (execução 49192392951, no
# iPhone pequeno: «127.0.0.1:13108: connection refused» depois de duas
# reinstalações seguidas de 3 s de espera). O pedido de teste lê a árvore do
# ecrã, que no iOS só o agente sabe ler.
set -euo pipefail
: "${UDID:?}"
maximo="${1:-60}"

inicio=$SECONDS
while [ $((SECONDS - inicio)) -lt "$maximo" ]; do
  if resposta=$(mobilecli dump ui --device "$UDID" --format text 2>&1) &&
    ! grep -qiE 'connection refused|"status": *"error"' <<<"$resposta"; then
    echo "O agente do mobilecli respondeu em $((SECONDS - inicio)) s."
    exit 0
  fi
  sleep 2
done
echo "O agente do mobilecli não respondeu em $maximo s."
exit 1
