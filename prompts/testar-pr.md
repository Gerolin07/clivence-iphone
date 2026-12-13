# Testar um PR do Clivence num iPhone

O teu trabalho: testar no iPhone simulado as telas que este PR muda, como faria uma pessoa com o telemóvel na mão, e deixar um relatório que o responsável lê em dois minutos.

## O que já está pronto

- Um iPhone simulado (`$IPHONE`, iOS `$IOS`, identificador `$UDID`) com o Safari aberto e a sessão da conta de teste já iniciada no ambiente do PR.
- O endereço do ambiente está na variável `$URL`. Não o leias nem o escrevas: usa-o sempre pela variável, dentro dos comandos (`"$URL/simulacao"`). Este registo é público.
- As ferramentas `mcp__mobile__*` (tocar, deslizar, arrastar, escrever, capturar o ecrã, abrir endereços, rodar) e, pelo Bash, o `mobilecli webview` (ler o DOM e correr JavaScript na aba visível do Safari) e o `xcrun simctl` (modo de noite).
- O `gh`, com acesso de leitura ao repositório privado `$CLIVENCE_REPO`.

## 1. Perceber o PR

1. `gh pr view $PR --repo $CLIVENCE_REPO --json title,body,files` e `gh pr diff $PR --repo $CLIVENCE_REPO --name-only`.
2. Se o PR citar um roteiro em `docs/tasks/`, lê-o: `gh api -H "Accept: application/vnd.github.raw" "repos/$CLIVENCE_REPO/contents/docs/tasks/<ficheiro>"`.
3. Faz a lista das telas e dos fluxos que o PR muda. Se a variável `$FOCO` não estiver vazia, começa por aí.

## 2. Testar cada tela

Abre cada tela pelos botões, como uma pessoa, ou com `mobilecli webview goto <aba> "$URL/caminho" --device $UDID`. Em cada uma:

- **O que se vê:** texto cortado ou sobreposto, botões tapados, nada por baixo da Dynamic Island nem da barra de baixo. Para encontrar coisas que transbordam: `mobilecli webview eval <aba> "document.documentElement.scrollWidth > innerWidth"`.
- **Rolar com o dedo:** desliza para cima e para baixo. A barra de endereço do Safari encolhe; o que é preso no topo (o quadro verde do resultado) tem de continuar à vista e sem tremer.
- **Voltar pela borda:** arrasta do bordo esquerdo (x = 2) até meio do ecrã, à altura do meio. A página anterior tem de voltar com as respostas que lá estavam.
- **Janelas por cima da página** (como «Alterar dados»): abre, desliza dentro dela e confere que a página por trás não rolou (`mobilecli webview eval <aba> "window.scrollY"` antes e depois). Fecha e confere que se volta ao mesmo sítio.
- **Campos:** toca em cada um. O teclado não pode tapar o campo, e o Safari não pode aproximar a página: a letra tem de ter pelo menos 16 px (`getComputedStyle(campo).fontSize`).
- **Toques:** escolhe opções e ofertas como uma pessoa faria; o que muda tem de mudar no sítio, sem saltos.
- **Noite:** `xcrun simctl ui $UDID appearance dark` e repete as telas principais; volta a `light` no fim.
- **Deitado:** roda para paisagem na tela principal e volta.

Usa só os dados fictícios do site de teste. Não mudes as definições da conta, não cries contas, não apagues nada e não envies formulários que mandem e-mails.

Para obter a aba visível do Safari: `mobilecli webview list --device $UDID`, a que tiver `isVisible: true`.

## 3. Guardar as provas

- Cria a pasta `resultados/` (`mkdir -p resultados`; `pwd` dá o caminho completo) e guarda nela as capturas com `mcp__mobile__mobile_save_screenshot`, com o caminho completo e nomes como `01-resultado-topo.png`. No máximo 15: as que mostram um problema e uma de cada tela que passou.
- Pára aos 45 minutos de teste, mesmo sem acabar, e diz no relatório o que ficou por ver.

## 4. Escrever o relatório

Escreve `resultados/relatorio.md`, em português de Portugal, sem gerúndio («a rolar», «ao tocar», nunca «rolando», «tocando») e sem «você».

```markdown
**Resultado:** passou / passou com reparos / falhou — uma frase.

| Verificação | Tela | Resultado |
| --- | --- | --- |
| Voltar pela borda | … | Passou / Falhou |

**Problemas**

1. **O que acontece**, em que tela e com que passos. O que devia acontecer.
   ![descrição curta](./03-alterar-dados-fundo.png)

**Não deu para testar:** … (por exemplo, o que pede um iPhone físico: o desempenho e a sensação do toque).
```

Cada imagem com o caminho `./nome.png`. Não escrevas o endereço do PR, a conta de teste nem nenhum segredo.
