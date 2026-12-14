# Clivence: teste no iPhone

O Claude testa as telas de um PR do Clivence num iPhone simulado (o Simulador do iOS, com o Safari do iOS), num Mac do GitHub, e deixa o relatório com as capturas no próprio PR.

Este repositório é público só porque os runners macOS do GitHub são grátis em repositórios públicos. Não tem o código do Clivence. O endereço do PR e a conta de teste nunca aparecem aqui. O relatório fica como comentário no PR, e as capturas num repositório privado à parte, `Gerolin07/clivence-iphone-resultados`.

## Como se corre

- No GitHub: **Actions → Testar no iPhone → Run workflow**, com o número do PR.
- Pela linha de comandos: `gh workflow run iphone.yml --repo Gerolin07/clivence-iphone -f pr=161`.

Cada execução liga dois iPhones simulados, um pequeno e um grande, ao mesmo tempo, e leva uns 20 a 50 minutos.

## Segredos do repositório

| Nome | O que é |
| --- | --- |
| `CLAUDE_CODE_OAUTH_TOKEN` | Token de um ano do plano Max do responsável, gerado com `claude setup-token` no computador. Usa os limites do plano, não os créditos da API |
| `CLIVENCE_TOKEN` | Token de acesso fino do GitHub, só para `Gerolin07/clivence`: Contents (só ler), Commit statuses (só ler, onde a Railway escreve o endereço do PR), Pull requests (ler e escrever, para comentar) e Deployments (só ler); 90 dias. Não escreve no código nem faz merge |
| `RESULTADOS_TOKEN` | Outro token de acesso fino, só para `Gerolin07/clivence-iphone-resultados`: Contents (ler e escrever); 90 dias |
| `EMAIL_DE_TESTE` | E-mail da conta de teste do site de teste, sem 2FA e sem administrador |
| `PALAVRA_PASSE_DE_TESTE` | Palavra-passe dessa conta |

## Ficheiros

- `.github/workflows/iphone.yml`: o fluxo.
- `scripts/endereco-do-pr.sh`: encontra o endereço do ambiente do PR, sem o escrever no registo.
- `scripts/ler-pr.sh`: grava num ficheiro local o título, a descrição, os ficheiros mudados e o roteiro do PR, para o Claude os ler sem token do GitHub.
- `scripts/ligar-iphone.sh`: cria e liga o iPhone simulado.
- `scripts/esperar-agente.sh`: espera, até 60 s, que o agente do mobilecli no iPhone responda, e diz quanto levou.
- `scripts/entrar.sh`: abre a sessão da conta de teste no Safari do iPhone.
- `prompts/testar-pr.md`: o que o Claude faz.
- `scripts/publicar.sh`: guarda as provas e comenta no PR.
