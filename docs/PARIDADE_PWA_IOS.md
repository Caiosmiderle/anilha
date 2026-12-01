# O que o site (PWA) faz e o iPhone ainda não

Levantamento do Claude em 01/12/2026, a pedido do Caio, pensando em tornar o app de iPhone o principal e deixar o site como opção. Não é lista de tarefas desta versão: é o mapa para a migração.

Base: `claude/ios-live-activity` (iPhone 0.23.0) comparada com as telas do site em `src/screens`. Conferi pelo código (rótulos, menus e funções chamadas), não pelo uso no aparelho. Onde escrevi "parcial", o iPhone tem a função, mas falta parte do que o site oferece.

Legenda: **tem**, **parcial**, **falta**, **no site** (o iPhone abre o site no navegador).

## 1. Treino em andamento (site: `Session.tsx`, `SetEditSheet.tsx`, `FocusMode.tsx`)

| Opção no site | iPhone | Observação |
| --- | --- | --- |
| Registrar série com um toque, editar carga e repetições antes | tem | |
| Esforço da série (repetições na reserva) | tem | |
| Descanso: somar ou tirar 15 s, pular | tem | |
| Aviso de fim de descanso | tem | Local, com o app fechado |
| Modo foco e lista | tem | |
| Minimizar, concluir e descartar treino | tem | |
| Ignorar a sugestão de carga | tem | |
| Trocar exercício (com motivo) | parcial | O iPhone troca, mas não pergunta o motivo |
| Deixar para o fim, fazer agora | tem | |
| Pular exercício | parcial | O site pergunta um motivo opcional; o iPhone pula direto |
| Voltar exercício pulado | tem | Desde 0.23.0 |
| Mais uma série, uma série a menos | tem | Desde 0.23.0 |
| Editar série já feita durante o treino: trocar aquecimento/trabalho, nota da série, desfazer "feita", apagar | falta | Hoje o iPhone só corrige série depois que o treino termina |
| Adicionar exercício ao treino | falta | Também falta "Adicionar exercício" ao repetir um treino |
| Digitar séries em texto ("6kg 15 15 15 pesado") | falta | Precisa portar o leitor de texto (`applyParsedSets`) |
| Marcar dor (articulação) | falta | Dado de saúde: só com o consentimento, como no site |
| Nota do exercício e nota do treino | falta | |
| Ver histórico do exercício no meio do treino | falta | |
| Live Activity na tela bloqueada | só no iPhone | Desde 0.23.0 |
| Jogo de cartas no descanso | tem | |

## 2. Exercícios e catálogo (site: `Library.tsx`, `ExerciseDetail.tsx`, `HowToSheet.tsx`)

| Opção no site | iPhone | Observação |
| --- | --- | --- |
| Catálogo com busca e filtro por grupo | tem | |
| Como fazer: imagens, dicas, erros comuns, vídeo | tem | |
| Criar exercício (nome, grupo, equipamento, como medir, composto, articulações) | tem | |
| Gráfico e histórico do exercício na tela do exercício | parcial | Existe em Histórico > Progresso, não na tela do exercício |
| Incremento mínimo de carga | falta | Muda a progressão; vale levar junto com o motor |
| Escrever a "Sua nota" do exercício | parcial | O iPhone só mostra a nota |
| Arquivar exercício próprio | falta | |
| Substitutos sugeridos | tem | Desde 0.21.1 |

## 3. Fichas (site: `RoutineEdit.tsx`, `ReadyRoutines.tsx`, `FichaThread.tsx`)

| Opção no site | iPhone | Observação |
| --- | --- | --- |
| Criar, editar e apagar ficha; séries, faixa, descanso, aquecimento, bi-set | tem | |
| Trocar exercício e tirar da ficha | tem | |
| Ordenar por grupo | falta | |
| Arquivar ficha (em vez de apagar) | falta | |
| Fichas prontas do Anilha | falta | O chat manda para o site |
| Enviar ficha para um amigo, conversa da ficha | no site | Depende da parte social |
| Exportar planilha (.xlsx) | falta | No iPhone sairia pelo menu de compartilhar |
| Revisão da ficha pelo Waltér | tem | Só admin, como no site |

## 4. Hoje, plano e calendário (site: `Today.tsx`, `Plan.tsx`, `Calendar.tsx`, `WeekPlan.tsx`)

| Opção no site | iPhone | Observação |
| --- | --- | --- |
| Cartão do dia, ajustes do dia, treinar outra ficha | tem | |
| Explicação do porquê do treino ("Mostrar explicação") | falta | |
| Registrar corrida e registrar cardio à mão | falta | O iPhone mostra as corridas, mas não registra |
| Semana leve (aceitar, recusar, voltar ao normal) | falta | O motor no iPhone já respeita a semana leve marcada pelo site |
| Foguinho de dias seguidos | falta | |
| Recordes da semana | parcial | O iPhone mostra recordes no treino e no progresso |
| Lembrete de treino | tem | Desde 0.23.0, local; o site usa web push |
| Resumo da semana no domingo às 20h | falta | Dá para fazer local, recalculando a cada treino |
| Plano novo, perfil de treino, calendário, semana do plano | tem | |
| Prova alvo e ritmos de corrida | parcial | O iPhone tem a prova no perfil; o cartão de ritmos não |

## 5. Histórico (site: `History.tsx`, `SessionDetail.tsx`, `BodyTab.tsx`, `DuplicateRuns.tsx`)

| Opção no site | iPhone | Observação |
| --- | --- | --- |
| Lista, treino concluído, evolução, análise da IA | tem | |
| Corrigir e apagar série de treino concluído, apagar treino | tem | |
| Adicionar série a um treino concluído | falta | |
| Repetir este treino | falta | |
| Compartilhar o cartão do treino (imagem) | falta | No iPhone seria `ShareLink` com a imagem gerada |
| Peso e medidas | tem | |
| Corridas repetidas (juntar) | falta | |

## 6. Conta, ajustes e o resto (site: `Profile.tsx`, `Settings.tsx`, `Onboarding.tsx` e telas sociais)

| Opção no site | iPhone | Observação |
| --- | --- | --- |
| Entrar com código por e-mail | tem | |
| Cadastro completo (perguntas, consentimentos, nome) | falta | Conta nova ainda nasce no site |
| Unidade (kg/lb), descanso padrão, modo retorno | parcial | Modo retorno tem; unidade e descanso padrão só no site (o iPhone respeita o que está salvo) |
| Aparência, jogo do descanso | só no iPhone | |
| Amigos, grupos, convites, mensagens, avisos (sino) | no site | O maior bloco que falta |
| Fale com o Anilha | no site | |
| Conexão com o CRUNNING | no site | |
| Privacidade, seus dados (exportar), créditos, apagar conta | no site | Apagar conta precisa existir dentro do app se um dia for para a App Store |
| Painel de admin | no site | Pode ficar só no site |

## O que eu levaria em conta antes de migrar

- **Push de verdade exige conta paga da Apple.** Tudo o que o iPhone avisa hoje é local: descanso, lembrete de treino e a Live Activity. Avisos que nascem no servidor (reação de amigo, convite, mensagem, ficha recebida) precisam do APNs, que a conta gratuita não tem. Sem a conta paga, a parte social no iPhone funciona, mas só mostra novidades quando o app abre.
- **Instalar a cada 7 dias.** Com o Apple ID gratuito, o app vence uma semana depois de cada instalação. Para ser o app principal de outras pessoas, só com a conta paga (TestFlight ou App Store).
- **Ordem que eu sugiro**, do que mais pesa no treino para o que menos pesa:
  1. Treino em andamento: editar série durante o treino, adicionar exercício, notas, motivo ao pular e trocar, marcar dor.
  2. Registrar corrida e cardio, semana leve e repetir treino.
  3. Exercício completo (incremento, nota, arquivar, gráfico na própria tela) e fichas (arquivar, ordenar, fichas prontas, planilha).
  4. Cadastro de conta nova e privacidade dentro do app.
  5. Social, que é o bloco maior e depende da decisão sobre a conta paga.
- **O motor continua sendo um só.** O iPhone já roda o motor TypeScript do site pelo JavaScriptCore (plano novo, ajustes do dia). Para as próximas portas, o mesmo caminho evita que site e iPhone deem respostas diferentes.
