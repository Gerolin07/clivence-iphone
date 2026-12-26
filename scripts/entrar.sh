#!/usr/bin/env bash
# Entra na conta de teste pelo próprio Safari do iPhone simulado. A palavra-passe
# só passa por este passo, vinda dos segredos do repositório: o Claude recebe o
# Safari já com a sessão aberta e nunca a vê.
set -euo pipefail
: "${URL:?}" "${UDID:?}" "${EMAIL:?}" "${SENHA:?}"

# O separador à vista; sem nenhum marcado com isVisible, o único que houver.
aba_visivel() {
  mobilecli webview list --device "$UDID" 2>/dev/null |
    jq -r '([.data[]? | select(.isVisible == true)][0].id)
      // (if ((.data // []) | length) == 1 then .data[0].id else null end)
      // empty' || true
}

# Quando a entrada falha: uma captura do ecrã e a forma da resposta do
# mobilecli, sem endereços nem títulos, para o relatório privado do PR.
diagnostico() {
  mkdir -p resultados
  xcrun simctl io "$UDID" screenshot resultados/00-entrada.png >/dev/null 2>&1 || true
  lista=$(mobilecli webview list --device "$UDID" 2>&1 || true)
  forma=$(printf '%s' "$lista" |
    jq -c '{status, erro: (.message // .error // null), separadores: [(.data // [])[]? | del(.url, .title)]}' 2>/dev/null ||
    printf '%s' "$lista" | head -c 600 | sed -E 's#https?://[^ "]+#<endereço>#g')
  {
    echo "A entrada falhou: $1"
    echo
    echo "- mobilecli: $(mobilecli --version 2>&1 | head -1)"
    echo "- webview list: \`$forma\`"
    echo
    echo "![O ecrã no momento da falha](./00-entrada.png)"
  } >resultados/relatorio.md
}

# Qualquer outra paragem também deixa o diagnóstico no relatório.
trap 'diagnostico "o passo parou na linha $LINENO."' ERR

# O agente do mobilecli arranca no primeiro pedido e deixa o iPhone na página
# inicial, com o Safari atrás (execução 49164871205): arranca-se antes, e
# espera-se que responda antes de abrir o Safari (execução 49192392951).
if ! "$(dirname "$0")/esperar-agente.sh" 60; then
  mobilecli agent install --force --device "$UDID" >/dev/null 2>&1 || true
  if ! "$(dirname "$0")/esperar-agente.sh" 60; then
    echo "O agente do mobilecli não respondeu."
    diagnostico "o agente do mobilecli não respondeu, nem depois de reinstalado."
    exit 1
  fi
fi

# O primeiro arranque do Safari num iPhone acabado de ligar pode passar do
# tempo do openurl (execução 49161803952): abre-se o Safari antes, e o
# endereço tenta-se até três vezes.
xcrun simctl launch "$UDID" com.apple.mobilesafari >/dev/null 2>&1 || true
sleep 5
aberto=""
for _ in 1 2 3; do
  if xcrun simctl openurl "$UDID" "$URL/entrar"; then
    aberto=1
    break
  fi
  sleep 10
done
if [ -z "$aberto" ]; then
  echo "O iPhone não abriu o endereço."
  diagnostico "o iPhone não abriu o endereço."
  exit 1
fi

aba=""
reinicios=0
for _ in $(seq 1 45); do
  aba=$(aba_visivel)
  [ -n "$aba" ] && break
  # O agente pode parar de responder (execução 49166021471, no iPhone
  # grande: «connection refused»): instala-se de novo, até duas vezes.
  if [ "$reinicios" -lt 2 ] &&
    mobilecli webview list --device "$UDID" 2>&1 | grep -q "connection refused"; then
    reinicios=$((reinicios + 1))
    mobilecli agent install --force --device "$UDID" >/dev/null 2>&1 || true
    "$(dirname "$0")/esperar-agente.sh" 60 || true
  fi
  # Se o Safari saiu da frente, volta para a frente.
  xcrun simctl launch "$UDID" com.apple.mobilesafari >/dev/null 2>&1 || true
  sleep 2
done
if [ -z "$aba" ]; then
  echo "O Safari não abriu a página de entrada."
  diagnostico "o Safari não abriu a página de entrada."
  exit 1
fi
mobilecli webview wait "$aba" --state load --timeout 30000 --device "$UDID" >/dev/null || true

js=$(node -e '
const email = JSON.stringify(process.env.EMAIL);
const senha = JSON.stringify(process.env.SENHA);
process.stdout.write(`(() => {
  const form = document.querySelector("form");
  if (!form) return "sem-formulario";
  form.querySelector("[name=email]").value = ${email};
  form.querySelector("[name=password]").value = ${senha};
  form.requestSubmit();
  return "enviado";
})()`);
')
# Um comando ao Safari pode falhar uma vez (execução 51882648627, nos dois
# tamanhos): tenta-se de novo, em vez de parar o teste.
resposta=""
for _ in $(seq 1 10); do
  resposta=$(mobilecli webview eval "$aba" "$js" --device "$UDID" 2>/dev/null | jq -r '.data // empty' || true)
  [ "$resposta" = "enviado" ] && break
  sleep 3
  nova=$(aba_visivel || true)
  [ -n "$nova" ] && aba="$nova"
  # Se o envio entrou mas a resposta se perdeu, a página já é outra.
  caminho=$(mobilecli webview eval "$aba" "location.pathname" --device "$UDID" 2>/dev/null | jq -r '.data // empty' || true)
  case "$caminho" in
    "" | /entrar*) ;;
    *) resposta="enviado"; break ;;
  esac
done
if [ "$resposta" != "enviado" ]; then
  echo "Não encontrei o formulário de entrada ($resposta)."
  diagnostico "não encontrei o formulário de entrada ($resposta)."
  exit 1
fi

for _ in $(seq 1 20); do
  sleep 2
  aba=$(aba_visivel || true)
  [ -z "$aba" ] && continue
  caminho=$(mobilecli webview eval "$aba" "location.pathname" --device "$UDID" 2>/dev/null | jq -r '.data // empty' || true)
  case "$caminho" in
    /entrar/codigo*)
      echo "A conta de teste tem o 2FA ligado: desligue-o nessa conta."
      exit 1
      ;;
    /entrar*) ;;
    "") ;;
    *)
      echo "Sessão aberta."
      exit 0
      ;;
  esac
done
echo "A entrada não terminou. Confira o e-mail e a palavra-passe da conta de teste."
diagnostico "a entrada não terminou."
exit 1
