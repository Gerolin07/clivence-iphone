#!/usr/bin/env bash
# Cria e liga um iPhone simulado com o iOS mais recente do Mac: um ecrã pequeno
# e um grande, para apanhar o que só falha num deles.
set -euo pipefail
: "${TAMANHO:?}"

case "$TAMANHO" in
  pequeno) preferidos=("iPhone SE (3rd generation)" "iPhone 16e" "iPhone 17") ;;
  grande) preferidos=("iPhone 17 Pro Max" "iPhone 16 Pro Max" "iPhone 17 Pro") ;;
  *) echo "Tamanho desconhecido: $TAMANHO"; exit 1 ;;
esac

runtime=$(xcrun simctl list runtimes -j |
  jq -r '[.runtimes[] | select(.platform == "iOS" and .isAvailable)] | sort_by(.version | split(".") | map(tonumber)) | last | .identifier')
versao=$(xcrun simctl list runtimes -j |
  jq -r --arg r "$runtime" '.runtimes[] | select(.identifier == $r) | .version')

tipo=""
nome=""
for candidato in "${preferidos[@]}"; do
  tipo=$(xcrun simctl list devicetypes -j |
    jq -r --arg n "$candidato" '.devicetypes[] | select(.name == $n) | .identifier' | head -1)
  if [ -n "$tipo" ]; then
    nome="$candidato"
    break
  fi
done
if [ -z "$tipo" ]; then
  echo "Nenhum dos modelos pedidos existe neste Mac."
  exit 1
fi

# O teclado do ecrã tem de aparecer, como num iPhone a sério.
defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false

udid=$(xcrun simctl create "Clivence $TAMANHO" "$tipo" "$runtime")
xcrun simctl boot "$udid"
xcrun simctl bootstatus "$udid" -b
xcrun simctl status_bar "$udid" override --time "9:41" --batteryState charged --batteryLevel 100
xcrun simctl ui "$udid" appearance light

# O mobilecli precisa do seu agente no iPhone para ler as páginas do Safari e
# para tocar e deslizar (execução 49162774174: «agent is not installed»).
mobilecli agent install --device "$udid"
mobilecli agent status --device "$udid" || true

# Um agente acabado de instalar pode demorar a responder (execução
# 49192392951): espera-se por ele, até 60 s, com uma reinstalação pelo meio.
if ! UDID="$udid" "$(dirname "$0")/esperar-agente.sh" 60; then
  mobilecli agent install --force --device "$udid" >/dev/null 2>&1 || true
  UDID="$udid" "$(dirname "$0")/esperar-agente.sh" 60
fi

{
  echo "UDID=$udid"
  echo "MOBILECLI_DEVICE=$udid"
  echo "IPHONE=$nome"
  echo "IOS=$versao"
} >>"$GITHUB_ENV"
echo "Ligado: $nome, iOS $versao."
