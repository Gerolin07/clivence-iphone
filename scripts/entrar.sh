#!/usr/bin/env bash
# Entra na conta de teste pelo próprio Safari do iPhone simulado. A palavra-passe
# só passa por este passo, vinda dos segredos do repositório: o Claude recebe o
# Safari já com a sessão aberta e nunca a vê.
set -euo pipefail
: "${URL:?}" "${UDID:?}" "${EMAIL:?}" "${SENHA:?}"

aba_visivel() {
  mobilecli webview list --device "$UDID" 2>/dev/null |
    jq -r '[.data[]? | select(.isVisible == true)][0].id // empty' || true
}

xcrun simctl openurl "$UDID" "$URL/entrar"

aba=""
for _ in $(seq 1 45); do
  aba=$(aba_visivel)
  [ -n "$aba" ] && break
  sleep 2
done
if [ -z "$aba" ]; then
  echo "O Safari não abriu a página de entrada."
  exit 1
fi
mobilecli webview wait "$aba" --state load --timeout 30000 --device "$UDID" >/dev/null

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
resposta=$(mobilecli webview eval "$aba" "$js" --device "$UDID" | jq -r '.data // empty')
if [ "$resposta" != "enviado" ]; then
  echo "Não encontrei o formulário de entrada ($resposta)."
  exit 1
fi

for _ in $(seq 1 20); do
  sleep 2
  aba=$(aba_visivel)
  [ -z "$aba" ] && continue
  caminho=$(mobilecli webview eval "$aba" "location.pathname" --device "$UDID" | jq -r '.data // empty')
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
exit 1
