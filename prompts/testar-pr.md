# Testar um PR do Clivence num iPhone

O teu trabalho: testar no iPhone simulado as telas que este PR muda, como faria uma pessoa com o telemóvel na mão, e deixar um relatório que o responsável lê em dois minutos.

## O que já está pronto

- Um iPhone simulado (`$IPHONE`, iOS `$IOS`, identificador `$UDID`) com o Safari aberto e a sessão da conta de teste já iniciada no ambiente do PR.
- Tudo o que precisas do PR está em `contexto/pr.md`: o título, a descrição, os ficheiros mudados e o roteiro da tarefa. Não tens acesso ao GitHub, nem precisas dele.
- O endereço do ambiente está na variável `$URL`. Usa-o só pela variável, dentro dos comandos (`"$URL/simulacao"`), e nunca o imprimas.
- As ferramentas `mcp__mobile__*` (tocar, deslizar, arrastar, escrever, capturar o ecrã, rodar) e, pelo Bash, o `mobilecli webview` (ler o DOM e correr JavaScript na aba visível do Safari), o `xcrun simctl` (modo de noite) e o `sleep`.

## O que é privado e o que é público

- **Privado:** as capturas e o relatório que guardas em `resultados/` vão para o repositório privado `Gerolin07/clivence-iphone-resultados` e para um comentário no PR, que também é privado. Uma captura pode mostrar o endereço do PR, na barra do Safari ou nas sugestões do teclado: não faz mal. Nunca apagues uma captura nem deixes de a guardar por isso.
- **Público:** só o registo da execução neste repositório. As tuas mensagens não aparecem lá, mas, por cuidado, não imprimas o endereço (`echo "$URL"`) nem nenhum segredo.
- O GitHub tapa o endereço com `***` em todo o registo público (confirmado na execução 49192392951). Se o vires nas respostas dos comandos, isso é só do teu lado: não é uma fuga e não o contes no relatório.
- Em lado nenhum escrevas o e-mail ou a palavra-passe da conta de teste.

## 1. Perceber o PR

1. Lê `contexto/pr.md`. O roteiro pode ter várias partes: o título do PR diz qual é a deste.
2. Faz a lista das telas e dos fluxos que o PR muda. Se a variável `$FOCO` não estiver vazia, começa por aí.
3. O mínimo é chegar ao ecrã que o PR muda (por exemplo, o resultado da simulação) e testá-lo. Se ficares preso antes, diz no relatório onde e porquê.

## 2. Como tocar

- Toca pelas coordenadas de uma captura recente (`mcp__mobile__mobile_take_screenshot`), com `mcp__mobile__mobile_click_on_screen_at_coordinates`, e não pela referência da lista de elementos: na primeira execução, os toques pela referência caíram noutros sítios e mudaram respostas sem querer. As coordenadas são as do ecrã que `mcp__mobile__mobile_get_screen_size` devolve; se a captura tiver outro tamanho, converte na mesma proporção.
- Depois de cada toque, espera (`sleep 1`; 2 a 3 segundos quando a página carrega) e tira outra captura para confirmar que aconteceu o que querias, antes do passo seguinte.
- **O formulário cresce quando respondes:** aparecem perguntas novas, e tudo o que está por baixo muda de sítio. Tira a captura imediatamente antes de cada toque e nunca uses as coordenadas de uma captura de antes de responder. Para chegar a um campo ou botão mais abaixo, centra-o primeiro com `mobilecli webview eval <aba> "document.querySelector('<seletor>').scrollIntoView({block: 'center'})" --device $UDID` (os seletores vêm de `mobilecli webview query <aba> "<etiqueta>" --device $UDID`), espera 1 s, tira a captura e só depois toca.
- Antes de escrever num campo, confirma na captura que é o campo certo.
- Se um toque mudou uma resposta ou uma escolha que não querias mudar, volta a pô-la como estava antes de continuar, e conta-o no relatório.

## 3. Testar cada tela

Abre cada tela pelos botões, como uma pessoa, ou com `mobilecli webview goto <aba> "$URL/caminho" --device $UDID`. Em cada uma:

- **O que se vê:** texto cortado ou sobreposto, botões tapados, nada por baixo da Dynamic Island nem da barra de baixo. Para encontrar coisas que transbordam: `mobilecli webview eval <aba> "document.documentElement.scrollWidth > innerWidth"`.
- **Rolar com o dedo:** desliza para cima e para baixo. A barra de endereço do Safari encolhe; o que é preso no topo (o quadro verde do resultado) tem de continuar à vista e sem tremer.
- **Voltar:** primeiro pelo gesto da borda, num arrasto lento com uma pausa no início, nas mesmas coordenadas dos toques: `mobilecli io drag --device $UDID 0,<meio da altura>,<60 % da largura>,<meio da altura> --hold 400 --duration 900`. Se a página não voltar, tenta outra vez a partir de x = 2. Confere pela captura e por `mobilecli webview eval <aba> "location.pathname" --device $UDID`. Se nenhuma das duas tentativas voltar, o simulador não aceitou o gesto: testa o voltar pelo botão de voltar do Safari e escreve na tabela «Gesto da borda: por testar no iPhone físico». Em qualquer dos casos, a página anterior tem de voltar com as respostas que lá estavam.
- **Janelas por cima da página** (como «Alterar dados»): abre, desliza dentro dela e confere que a página por trás não rolou (`mobilecli webview eval <aba> "window.scrollY"` antes e depois). Fecha e confere que se volta ao mesmo sítio.
- **Campos:** toca em cada um. O teclado não pode tapar o campo, e o Safari não pode aproximar a página: a letra tem de ter pelo menos 16 px (`getComputedStyle(campo).fontSize`).
- **Toques:** escolhe opções e ofertas como uma pessoa faria; o que muda tem de mudar no sítio, sem saltos.
- **Noite:** `xcrun simctl ui $UDID appearance dark` e repete as telas principais; volta a `light` no fim.
- **Deitado:** roda para paisagem na tela principal e volta.

Usa só os dados fictícios do site de teste. Não mudes as definições da conta, não cries contas, não apagues nada e não envies formulários que mandem e-mails.

Para obter a aba visível do Safari: `mobilecli webview list --device $UDID`, a que tiver `isVisible: true`.

## 4. Guardar as provas

- Cria a pasta `resultados/` (`mkdir -p resultados`; `pwd` dá o caminho completo) e guarda nela as capturas com `mcp__mobile__mobile_save_screenshot`, com o caminho completo e nomes como `01-resultado-topo.png`. No máximo 15: as que mostram um problema e uma de cada tela que passou. Não apagues capturas.
- Pára aos 45 minutos de teste, mesmo sem acabar, e diz no relatório o que ficou por ver.

## 5. Escrever o relatório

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

Cada imagem com o caminho `./nome.png`. No texto, não escrevas o endereço do PR, a conta de teste nem nenhum segredo.
