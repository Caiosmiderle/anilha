# Registro entre Codex e Claude

## Cadastro de pessoa nova pelo iPhone (0.26.0), Claude, 16/12/2026

- Pedido do Caio, repassado pela sessão do C.A.I.: o pai e o irmão dele devem conseguir usar o app do iPhone do zero.
- `EntrarView`: o texto avisa que, na primeira vez, o mesmo código cria a conta. O erro e o reenvio do código já existiam.
- `ConsentimentoView` (nova, em `CadastroView.swift`): o aceite dos termos do site com o mesmo resumo, links para /privacidade/ e /termos/, Sair e Apagar conta (reaproveita `ApagarConta` de `VoceView`, que deixou de ser private). Grava pelo `record_consent` com `kind` "termos". `ContaStore.versaoTermos` precisa acompanhar `TERMS_VERSION`, e o teste `src/sync/__tests__/consentIos.test.ts` confere isso e o texto. Nenhum texto jurídico novo.
- `CadastroView`: sem perfil de treino nem plano depois da primeira sincronização (`precisaCadastro`), cria o perfil padrão (`criarPerfilSeFaltar`, igual ao `defaultProfile` do site) e abre o `PlanoNovoView` com `cadastro: true`. Nesse modo pede nome e sobrenome, esconde "Salvar só as respostas" e troca os textos. Ao salvar o plano, o app abre nas abas.
- `AnilhaApp`: a ordem de telas passou a ser entrar, termos, cadastro e abas. Sem resposta do servidor sobre os termos (offline), nada trava, como no site.
- Saúde continua fora do cadastro: o pedido segue em Você > Privacidade.
- Versão 0.26.0. Não foi compilado no Windows; a confirmação vem do CI.

## Superior e inferior com 4 fichas a partir de 3 dias, Claude, 15/12/2026

- Pedido do Caio: com 3 dias, superior e inferior virava A, B, A, com a mesma ficha de superior duas vezes na semana.
- `fichasFor` passa a aceitar 2 ou 4 fichas em superior e inferior (`upperLowerCount`). Com 3 dias ou mais, a sugestão é 4: a semana faz A, B, C e a seguinte continua. Qualquer outro número, como o 3 dos planos antigos, cai na sugestão. Com foco em pernas e até 3 dias, dá para pedir a segunda ficha de parte de cima (3 ou 4).
- `fichaChoices` diz as opções e a sugestão de cada divisão. A pergunta "Quantas fichas?" aparece em superior e inferior, com a sugestão no rótulo. `pickSplit` faz a divisão nova começar na sugestão dela, para o 4 de superior e inferior não virar A a D em grupos (o e2e `fichas.spec` pegou isso).
- `suggestedSplit` devolve 4 fichas para superior e inferior. Waltér: `fichas` aceita 2; sem `divisao`, 2 é superior e inferior e 3 a 5 seguem sendo grupos. Contagem fora das opções da divisão é recusada.
- iPhone: `PlanoNovoView` ganhou o seletor para superior e inferior, e `AgentChat.swift` usa 4 no contexto. Só chega com IPA novo. O gerador do iPhone é o `plan-engine.js` regenerado.
- Testes: 1045 unitários, e2e `fichas`, `foco`, `perfil-treino` e `prova`, tsc, check-text, `generate-ios --check`.
- Auditoria da divisão, todos os itens com o OK do Caio:
  - Corpo inteiro C (`corpo_inteiro_c`, slots próprios e com foco em pernas). Tocar em "Corpo inteiro" com 3 dias ou mais abre um pop-up oferecendo a C. A sugestão automática segue A e B, e a pergunta de fichas já diz "Sugerido: A a C". Migração `20261215000027` dá o nome no lembrete.
  - Ficha única de cima ou de baixo (`aloneInRotation`, `UPPER_ALONE`, `LOWER_ALONE`): puxada, remada, elevação lateral e cadeira extensora entram.
  - Teto da semana: todos os exercícios do grupo descem a 2 séries antes de algum sair. O volume é o mesmo e a sessão mantém a variedade (pergunta do Caio sobre recuperação).
  - Por grupos: a sugestão é uma ficha por dia (4 dias, A a D; 5 ou mais, A a E). Escolher A a C com mais dias segue possível.
  - "Parte de cima A" quando existe a B (`splitLabelIn`). As razões deixam "superior A" com A maiúsculo.

## Compartilhar treino, conversas do Waltér guardadas, apagar conta e Hoje sem relógio de um minuto, Claude, 15/12/2026

- Branch `claude/iphone-polimento`, a partir da `main` 4816a35. Pedidos do Caio: o Super App ainda fecha "do nada" no Anilha; no iPhone não dá para compartilhar o treino com a imagem que o CRUNNING e o PWA têm; o Waltér não mostra conversas antigas; deixar o Anilha pronto para a App Store, igual dentro e fora do C.A.I.
- `AnilhaCore/ShareCard.swift`: `shareCardData` de `src/lib/shareCard.ts` (melhor série, volume só das séries com peso, recordes da sessão, no máximo 6 exercícios). Testes em `ShareCardTests.swift` com os casos do `shareCard.test.ts`.
- `App/Telas/CompartilharTreino.swift`: a imagem de `shareCardImage.ts` em SwiftUI (1080 x 1920, `ImageRenderer` com scale 1), prévia e `ShareLink`. Botão "Compartilhar treino" no treino concluído (`TreinoView`), só com séries feitas.
- Waltér: nem o site nem o iPhone guardavam a conversa (só memória; a migração 19 diz "a conversa fica no telefone"). Agora o iPhone guarda em `Application Support/walter/<conta>.json` (`ConversasWalter.swift`): só no aparelho, fora do backup do iCloud, até 30 conversas. "Nova conversa" deixa a atual em Conversas anteriores (botão de relógio no topo e lista na tela vazia); dá para reabrir e continuar. Saem com Apagar, Sair da conta e quando a permissão de saúde é tirada (`limparChat`). Propostas de uma abertura anterior do app aparecem como indisponíveis (o cache das propostas é limpo ao abrir), com a decisão já tomada guardada na conversa. **O site continua sem guardar**: decidir com o Caio se vale fazer o mesmo no PWA (IndexedDB).
- `ContaRaiz`: Hoje e Plano estavam dentro de `TimelineView(.periodic(by: 60))`, o que redesenhava as duas abas inteiras (menu e navegação dentro) a cada minuto; é o mesmo padrão do relógio do treino que já derrubou o app em 07/12. Agora `hoje` é um `@State` que muda ao voltar ao app e com `significantTimeChangeNotification` (meia-noite, fuso). É candidato ao fechamento, não prova: falta o relatório `.ips` do aparelho.
- Você: "Apagar conta e dados" no iPhone (`apagarConta` chama o RPC `delete_account`, como `DeleteAccountSheet`, depois `sair`). A App Store exige apagar a conta dentro do app (diretriz 5.1.1(v)).
- Validação: Swift só no CI. Não testado no aparelho. Revisão pelo Codex: **PENDENTE**.

## Cardio no iPhone e relógio do treino sem redesenhar a tela, Claude, 07/12/2026

- Branch `claude/cardio-iphone`, levada à `main` com a autorização do Caio para o C.A.I. Pedidos dele: registrar cardio feito fora pelo iPhone, como o site faz, e o treino estava "bugado" (vídeo: o menu "…" pulava aberto e o app fechou sozinho ao abrir o menu).
- `AnilhaCore/Cardio.swift`: tipos de `engine/cardio.ts`, `parseDuration` do RunSheet, `save`/`delete` de `ops.ts` (saveRun/deleteRun) com os recordes de corrida recalculados no mesmo lote (`runMilestones` e `recomputeRunRecords`), `validate` com as regras da tabela `runs` (migrações 1, 9 e 21). As linhas com `source = crunning` ficam só leitura, como no site. `fromStrava` mapeia `sport_type` do Strava, mas **nada lê o Strava**: o CRUNNING só envia ao Strava porque a política da API proíbe dados do Strava em IA, e o Waltér leria esses cardios. Testes em `CardioTests.swift`.
- `AnilhaCache`: `runs` entra no que o iPhone grava, com `Cardio.validate` e recusa de linha do CRUNNING.
- Telas: `CardioView.swift` (FolhaCardio: tipo, dia, tempo, distância quando o esporte tem, tipo da corrida, esforço, nota). "Registrar cardio" no cartão de hoje; no histórico, o detalhe de um cardio tem Editar (apagar dentro da folha). Títulos do histórico por `Cardio.name` (caminhada, remo e escada não tinham nome).
- `ExecucaoTreino`: a tela inteira estava dentro de um `TimelineView` de 1 s, com o menu do treino junto; agora só `RelogioTreino` e `ContagemDescanso` andam a cada segundo e o fim do descanso vem de `.task(id: end)`. `RestGameState.update` é chamado no início, no fim e ao voltar para o app, não mais a cada segundo.
- Diferença do site: no iPhone "1h05" é 1 hora e 5 minutos; o `parseDuration` do RunSheet troca o "h" por ":" e lê 1 min 5 s. Corrigir no site também (decidir com o Caio).
- Validação: Swift só no CI (o primeiro run pegou o "1h05" acima). Revisão pelo Codex: **PENDENTE**. Não testado no aparelho.

## Treino deitado, token do CRUNNING pela conta e Botão de Ação no C.A.I., Claude, 06/12/2026

- Pedido do Caio: "no Anilha faz sentido a tela ficar de lado durante o treino" (o resto em pé) e o Botão de Ação marcar "Série feita" e começar o descanso. Branch `claude/ios-treino-deitado`, a partir da `main` 40873cb.
- Orientação: `OrientacaoTreino` (Servicos) guarda a máscara; `ExecucaoTreino` libera deitado ao aparecer e devolve em pé ao sumir; `AnilhaMain.swift` ganhou um delegate que responde ao iOS; `project.yml` passa a declarar retrato e paisagem no iPhone. No C.A.I. quem responde é o delegate do casco, pela `AnilhaEntrada.orientacoes`.
- Tela do treino deitada (`verticalSizeClass == .compact`): cabeçalho e números à esquerda, controles (descanso, editor, Série feita) numa coluna de 340 pt à direita. Em pé, nada muda (os controles saíram para `controles(resting:left:)`).
- `ContaStore.gerarTokenCrunning()`: a RPC `crunning_generate_token` com a sessão logada (revoga o token anterior, como o botão do site). Só o C.A.I. chama, uma vez, quando o CRUNNING ainda não tem token.
- O Botão de Ação mora no C.A.I. (`Casco/Atalhos.swift`); do Anilha usa `LiveWorkout.snapshot` + `registrarPelaTelaBloqueada`, o caminho do botão da Live Activity.
- Validação: `iosDemo.test.ts` passa no Windows; Swift no CI desta branch. Revisão pelo Codex: **PENDENTE**.

## Treino no iPhone com as ações do site, Claude, 06/12/2026

- Pedido do Caio (vídeo do C.A.I.): o treino no iPhone tinha menos opções que o do PWA ("desfazer um exercício, trocar, criar um novo do zero"). Branch `claude/ios-treino-paridade`, a partir da `main` 86a97ab.
- AnilhaCore: `QuickEntry.parse` (porte de `quickEntry.ts`, com os exemplos de `signals.test.ts`) e `WorkoutEdits.swift` com `startBlank`, `addExercise`, `markPain`, `note`, `uncomplete`, `toggleKind` e `applyParsed` (ops.ts). `skip` e `substitute` aceitam o motivo (`skip_reason`, `substitution_reason`, até 200 caracteres). `uncomplete` também para o descanso que a série desfeita começou (no site ele seguia contando). Testes em `WorkoutEditsTests`.
- AnilhaCache: `pain_reports` entra no que o iPhone grava, só com a permissão de saúde ligada e articulação válida (o `pain_joint` do item vai no mesmo lote; exigir a permissão também nele quebrava `testAdjustmentQueuePersistenceUndoAndConflict`, que semeia itens com dor, no CI 47715189897). O servidor já zera esses dados sem consentimento (`sync_push`, migração 10). `pain_reports` continua fora do pull (o iPhone não lê relatos antigos).
- Telas: menu do exercício em grupos (Fazer agora, Deixar para o fim, Trocar; Digitar séries, Mais uma, Uma a menos; Marcar dor, Nota do exercício, Ver histórico; Pular com motivo). Menu do treino: Adicionar exercício e Nota do treino. Troca com motivo opcional em cápsulas. Série feita: "Desfazer série" no cartão de esforço e no toque longo da linha (com trocar tipo e nota da série). "Treino em branco" na folha "Treinar outra ficha" do Hoje; sem exercícios, a tela pede o primeiro. Folhas novas em `FolhasTreino.swift`.
- O aquecimento vai para o exercício adicionado quando ele é o primeiro com carga e nada foi feito (`withWarmup`, regra do iPhone); "Digitar séries" não mexe no aquecimento.
- Validação: `iosDemo.test.ts` passa no Windows; Swift compila e testa só no CI desta branch. Revisão pelo Codex: **PENDENTE**.

## Entrada separada para o C.A.I. Superapp, Claude, 06/12/2026

- Pedido do Caio: juntar CRUNNING, Anilha e imacros num app só (repo novo `Caiosmiderle/cai-superapp`, os três como submódulos), com autorização dele para entrar direto na `main` dos três repos. Feito na branch `claude/superapp-entrada` e levado à `main`.
- `@main` do app saiu de `ios/App/AnilhaApp.swift` para `ios/App/AnilhaMain.swift` (mesmo conteúdo); `ContaRaiz` deixou de ser `private` para o super app mostrá-la. Na extensão, o `@main` foi para `ios/Widgets/AnilhaWidgetsMain.swift`, que só repassa `AnilhaWidgets().body`.
- `ContaStore`: com a flag `SUPERAPP` (só o super app define), o `CacheLeitura` usa `Application Support/anilha.store`, porque lá o banco padrão do SwiftData é do CRUNNING. Sem a flag, nada muda.
- Validação: o primeiro CI `iOS` da branch (run 47711238108) caiu no teste `iosDemo.test.ts`, que procurava o `@main` em `AnilhaApp.swift`; agora lê `AnilhaMain.swift` (iosDemo e iosChat passam no Windows). O super app compilou com estes arquivos (cai-superapp build-1). Revisão pelo Codex: **PENDENTE**.

## Pedidos do Waltér: importar plano, peito inferior, treino de X minutos, execução no chat, ficha nova no iPhone e dias forçados, Claude, 04/12/2026

- Origem: pedidos registrados pelo Waltér (`agent_requests`), lidos com o OK do Caio. O único de fora (28/11) pedia para importar um plano escrito de 4 dias; o resto, do Caio.
- Pedido guardado: migração 26 (aplicada em produção) sobe `agent_requests.pedido` de 300 para 4000 caracteres; a caixa do chat ia até 500 no site e 2000 no iPhone, agora 4000 nos dois. Teste `tests/db/agent_requests.test.ts`. **Para a revisão jurídica**: o pedido guarda mais texto da pessoa.
- Importar plano: `nova_ficha` aceita `descanso_segundos` e `aquecimento` (null usa o padrão); prompt manda uma ficha por treino sem ajustar nada.
- Peito inferior: 5 exercícios (170 no catálogo). Crossover de cima para baixo sem imagem livre (Buscar no YouTube); paralelas com o tronco à frente reaproveita a imagem das paralelas; gravitron por repetições (a carga dele é ajuda). Imagens pela `importar-midia` de uso único, desligada de novo.
- Treino de X minutos: prompt com a tabela de `exercisesForMinutes` (gerada da função), nova_ficha e nunca propor_plano; catálogo do prompt com os músculos principais; perguntado sobre um músculo, lista todas as opções.
- Execução no chat: ferramenta `mostrar_execucao` (site e iPhone), cartão com imagens, dicas e atribuição. O motor (`execute.ts`) não importa `howto.json`: o servidor local do CI não abria o JSON.
- Ficha nova no iPhone: `AgentChat.newFicha` e `newFichaChanges` em Swift, cache `guardarPropostaNova` e `decidirChat` para `kind: nova`; 5 vetores de paridade novos (30 no total). O resumo das fichas para o modelo passou a ter descanso e aquecimento nos dois lados.
- Dias forçados: `propor_plano.forcar_dias` vira `force_gym_days`; o resultado avisa quando o gerador sugeriu menos dias.
- Publicado: `main` em 38b6a2b (site); funções `agente`, `analise-treino`, `revisao-ficha` e `troca-crunning` pela CLI 3.4.0 (a 3.5.0 é bloqueada pelo Controle de Aplicativo do Windows). `supabase/config.toml` agora registra `agente` com `verify_jwt = false`.
- Instável: `troca-padrao.spec.ts` falhou uma vez rodando junto com outros e passou sozinho.
- Revisão pelo Codex: **PENDENTE**. Não testado com conta real nem com o modelo.

## iPhone 0.24.0: build única das três sessões, Claude, 02/12/2026

- Branch `claude/ios-0.24`, a pedido do Caio: junta `claude/ios-live-activity` (até b7eb20f), `claude/missao` (4f39192: músculos, troca padrão, suplementos) e `claude/progressao-backlog` (c4992c6: progressão em degraus, ritmo próprio, destaque da semana). Nada na `main`.
- Conflitos só neste arquivo e no `MARKETING_VERSION` (0.24.0). Artefatos do iOS gerados de novo sem diferença; typecheck, lint, 1114 testes unitários e os E2E de destaque e troca padrão passam no Windows.
- Primeiro CI (run 46565058153) quebrou na compilação dos testes: `MuscleCoverageTests` e `SwapPrefsTests` construíam `MuscleCoverage.Share` e `SwapPrefs.Habit`, cujo init memberwise é interno. Corrigido com `@testable import AnilhaCore`, como no `TrainingTests`.

## iPhone 0.23.1: aquecimento, Série feita e lembretes, Claude, 01/12/2026

- Mesma branch, commit `befb883`, depois do teste do Caio no aparelho. Build 57 verde (106 testes Swift).
- `Workout.withWarmup`: sem série feita no treino, o aquecimento vai para o primeiro exercício com carga da nova ordem (só o do antigo primeiro sai; o número de séries é mantido). Usado em mover, pular e voltar. O site só reordena: decidir se leva a regra para `ops.ts`.
- `SerieFeitaIntent` (LiveActivityIntent, `ios/Compartilhado`): compilado no app e na extensão; só o app (flag `ANILHA_APP`) chama `ContaStore.compartilhada.registrarPelaTelaBloqueada`, que abre os dados se o app acordou só para isso e usa `LiveWorkout.complete` (mesmos valores e checagens do toque no foco). `ContaStore.compartilhada` virou a conta do `AnilhaApp`.
- Fim do descanso no cartão: o `staleDate` não redesenhou no aparelho do Caio; o botão cobre esse caso. Permissão de notificação pedida no `.task` do treino.
- Lembretes: dia de academia sem `split_key` avisa como "treino"; aba Você mostra o próximo lembrete, a contagem pendente, permissão negada e Testar notificação.
- Revisão pelo Codex: **PENDENTE**, junto com a da 0.23.0.

## Progressão revista e treino destaque da semana, Claude, 30/11/2026

- Branch `claude/progressao-backlog`, base `origin/main` `a179633`. Pedidos do Caio ao olhar o próprio histórico: a meta repetia 10, 10 e 8 na semana seguinte; quando ele sobe a carga por conta própria, o app não acompanhava; cargas digitadas errado (5, 40, 6 kg) atrapalhavam; queria um treino destaque da semana. Também pediu metas com motivo (degraus redondos, não 11) e pesquisa em artigos.
- Motor (`src/engine/progression.ts` e `Progression.swift`): `next_values` por série com a carga mantida, em degraus de `REP_MARKS` dentro da faixa; séries mais leves antes da carga principal ficam; `dropLoadTypos` ignora carga 2,5x fora de duas vizinhas que concordam; ritmo próprio (acima da sugestão em 2 dos últimos 4, sem cair abaixo do piso) sobe a carga sem `confirm` nem `reps_first`. "Ignorar" desfaz também a meta de repetições (`changesLastTime`). Cartão do iPhone mostra "Meta de hoje".
- Destaque (`src/engine/highlight.ts`, `WeekHighlight.swift`): maior soma de ganho de força estimada (Epley) contra a vez anterior; 2,5% por exercício, 5% no treino, sem saltos de 50% ou mais nem voltas depois de 8 semanas. Card no Hoje do site e do iPhone; segunda e terça mostram o da semana passada. Testado com o histórico real do Caio fora do repositório (sem dado pessoal versionado).
- Regras e fontes em `docs/CIENCIA.md`; artigos pedidos ao Caio em `docs/PESQUISA_PROGRESSAO.md` (textos completos ainda não lidos).
- Validação: typecheck, lint, testes unitários e os geradores do iOS; vetores de paridade novos em `training.json` (progressão e destaque). Swift não compila neste Windows: testes Swift, archive e telas **PENDENTES** no CI. Nenhum E2E de tela rodado para o card novo.
- Em paralelo, outra sessão do Claude faz Live Activity e notificações em `claude/ios-live-activity`; os dois precisam ser juntados antes do .ipa. Revisão do Codex **PENDENTE**: conferir paridade Swift, a regra de degraus em faixas estreitas e o custo do cálculo do destaque no Hoje com histórico grande.

## iPhone 0.23.0: Live Activity, lembretes locais e voltar exercício, Claude, 01/12/2026

- Autor: Claude, a pedido do Caio. Branch `claude/ios-live-activity`, base `0d6fb4a` (`claude/missao`). Nada na `main`.
- **Live Activity do treino** (tela bloqueada e Dynamic Island), sem push: `LiveWorkout.snapshot` (AnilhaCore, puro) calcula exercício, "Série X de Y", alvo (mesmo texto do foco) e o descanso; `AtividadeTreino` inicia, atualiza e encerra a partir de `ContaStore.recarregar()` (toda gravação e pull passa por ali). O descanso conta com `Text(timerInterval:)`/`ProgressView(timerInterval:)`; `staleDate` = fim do descanso, e a tela troca para "Hora da série" quando o conteúdo fica velho. Concluído: resumo por 10 min; descartado, sessão sumida ou saída da conta: some na hora. Extensão `AnilhaWidgets` (só SwiftUI/WidgetKit/ActivityKit, sem pacotes) em `ios/Widgets`, atributos em `ios/Compartilhado`.
- **Conta gratuita:** a extensão gasta um App ID e pode contar no limite de 3 apps (o CRUNNING também tem extensão). O CI publica também `Anilha-sem-extensao.ipa` (mesmo app sem `PlugIns/`).
- **Lembretes locais:** `TrainingReminders.upcoming` porta a regra de `claim_due_reminders` (um por dia: academia no `gym_time`, ou véspera de corrida no `run_eve_time`), usando a projeção do calendário (rodízio, dias trocados), para os próximos 14 dias; `LembretesLocais` agenda `UNCalendarNotificationTrigger` só quando a lista muda. Seção "Lembretes" na aba Você grava `profiles.reminders` (o mesmo campo do site) e pede a permissão no toque. Resumo de domingo não portado. Aviso de fim de descanso intacto (`DescansoLocal`), agora também com chave na mesma seção.
- **Treino em andamento:** `Workout.unskip`, `addSet` e `removePendingSet` (portes de `ops.ts`), menu "⋯" visível em cada exercício da lista, "Voltar exercício" no cartão pulado e "Voltar exercício pulado" no menu do topo. `plannedSets` ganhou `startAt`.
- **Inventário PWA × iPhone** para a migração futura: [PARIDADE_PWA_IOS.md](PARIDADE_PWA_IOS.md).
- Testes: `LiveWorkoutTests` (snapshot, fim do treino, aquecimento, voltar/somar/tirar série, lembretes com feito, em andamento, descanso marcado e desligado). Resultado do CI no `PROGRESSO.md`.
- Não testado: aparelho real (Live Activity, Dynamic Island, troca para "Hora da série" no fim do descanso, lembretes). Roteiro na seção 9 de [ROTEIRO_TESTE_IPHONE.md](ROTEIRO_TESTE_IPHONE.md).
- Revisão pelo Codex: **PENDENTE**. Conferir a regra dos lembretes contra `claim_due_reminders`, a atualização da Live Activity em todos os caminhos de gravação e o limite de apps na conta gratuita.

## Suplementos no Waltér, troca que vira padrão e músculos da ficha, Claude, 30/11/2026

- Pedido do Caio: Waltér consultar o "Manual dos Suplementos" (Caio Bottura, 2017) quando perguntarem sobre suplementação. O Caio afirmou ter autorização do autor e pediu que o texto não fique disponível no repositório público.
  - Texto extraído do PDF, dividido em 42 seções e guardado fora do repositório, no computador do Caio (pasta `crunning-artifacts/anilha-conhecimento`). Carregado em `public.agent_knowledge` (migração 25: RLS sem políticas, sem grants para anon e authenticated; só a chave de serviço lê) por uma função de uso único `importar-conhecimento` com token (só o hash publicado), republicada desligada logo depois.
  - `agente` v5: ferramenta só de servidor `consultar_suplementos` (`src/agent/serverTools.ts`, só os títulos no repositório). A função lê a seção com a chave de serviço, devolve ao modelo e segue; o celular recebe só a mensagem final. Prompt: sem dieta nem cardápio; suplemento só com base no trecho, citando a fonte, sem protocolo individual; doença, remédio contínuo, gravidez, amamentação ou menor de 18 vão para médico ou nutricionista; não incentivar hormônios nem efedrina e DHEA.
  - Caixa-preta: OPTIONS 204, sem login 401, token inválido 403. Falta perguntar sobre creatina com uma conta real.
- Troca repetida: `src/engine/swapPrefs.ts` e `SwapPrefs.swift`. A mesma troca nos 2 últimos treinos concluídos da ficha mostra "Deixar na ficha" no treino (site e iPhone): troca na ficha, no treino aberto se o item não começou, e grava `onboarding.swap_prefs`, que o gerador respeita.
- Músculos da ficha: `src/engine/coverage.ts` e `MuscleCoverage.swift`, cartão na ficha (site e iPhone): séries por músculo por região, ajuda conta meia série, músculo zerado em destaque. iPhone: músculos em cada exercício do catálogo, da ficha e da troca, e filtro por músculo no catálogo.
- Testes: 1100 de unidade e os 2 novos de ponta a ponta (`tests/e2e/troca-padrao.spec.ts`) passando no Windows; Swift no CI.
- Pendente: publicar `analise-treino`, `revisao-ficha` e `troca-crunning` com o catálogo de 165 e juntar na `main` (esperando o login da CLI da Supabase pelo Caio).
- Revisão pelo Codex: **PENDENTE**.

## Catálogo com 165 exercícios, troca no iPhone e Waltér como chat, Claude, 17/11/2026

- Autor: Claude, a pedido do Caio ("quero mais exercícios", "a lista de substituição no IPA mostra uma lista imensa", "coloca o Waltér como chat no IPA igual do PWA"). Branch `claude/missao`.
- iPhone 0.21.x:
  - o Waltér abre por um acessório acima das abas (`tabViewBottomAccessory`), em folha por cima de qualquer aba; balões, sugestões que enviam, indicador de digitação e Nova conversa;
  - Trocar exercício usa `Substitutes.suggest` (`ios/AnilhaCore/Sources/AnilhaCore/Substitutes.swift`), porte do `suggestSubstitutes`, com vetores `Fixtures/substitutes.json` gerados do TS (todos os exercícios em 3 perfis) e teste `SubstitutesTests`. O catálogo embutido passou a levar `level`.
- Catálogo: 73 exercícios novos em `src/engine/exercises.ts` (nível, dicas e erros em `src/content/howto.json`, mapa em `scripts/media/mapa-repdb.json`). Planos gerados não mudam: o gerador escolhe por listas fixas de ids. Teste de substitutos do face pull atualizado (o crucifixo inverso na polia entra antes de outra parte do ombro).
- Imagens: `importar-midia` ligada com token de uso único (só o hash no código publicado, `verify_jwt` desligado durante a janela), 73 de 73 importadas sem falha para `midia-exercicios/repdb/<id>/`, URLs conferidas (200, image/webp), função republicada desligada (stub que recusa tudo, `verify_jwt` ligado). `src/content/media.json` com a mesma atribuição do RepDB.
- Funções regeneradas e a publicar: `agente`, `analise-treino`, `revisao-ficha`, `troca-crunning`.
- Teste `calendario-integrado` dependia da data real (janela de 1 dia do `troca-crunning`): o servidor local aceita `x-local-today` só em teste; produção usa o dia real.
- CI: opção `mac` no disparo manual (`macos-15-intel`) porque a fila de Mac ARM do GitHub ficou sem capacidade.
- Revisão pelo Codex: **PENDENTE**. Conferir músculos, padrões, articulações e níveis dos 73 novos e as dicas em pt-BR.

## iOS 0.19.0, ajustes do dia e outra ficha no Hoje, Codex, 13/11/2026

- Branch recebida limpa `codex/ios-hoje-ajustes`, base `73b044e`. Entrega somente local, sem escrita em `.git`; Claude revisa e commita. Revisão desta entrega **PENDENTE**.
- Hoje com ações Harbor, escolhas e prévia nativas, desfazer, resumo/itens ajustados e Treinar outra ficha. A escolha alternativa usa `conta.comecar` original; a entrada principal recalcula o ajuste. Nenhuma entrada durante treino ativo. Versão **0.19.0**.
- Funções puras do Hoje compartilhadas com o site; recomendação/ajuste executados pelo TS real no JavaScriptCore existente. Catálogo na ordem do IndexedDB. `day_overrides` na fila atômica, saúde na UI/cálculo/fila, conta/data conferidas. Corrigida por inspeção a reentrada de ajuste de articulação pelo pull após revogação; runtime Apple pendente. Sem esquema/RPC/pacote novo.
- **85 testes TS em 18 arquivos do CI**, mais **25** de planejamento/recomendação, três geradores `--check`, lint, typecheck, build, Bash e diff passaram. Três testes novos repetidos após ampliar a fixture. **43 cenários e 25 escritas/desfazeres** do site; quatro métodos Swift preparados. Falhas intermediárias corrigidas e descritas no parecer.
- `swift test` tentado, comando ausente. Testes Swift, archive Release/Swift 6/iOS 26, capturas, iPhone e sync real **PENDENTES**; nenhum E2E executado. Demo `hoje-ajuste` na matriz de 31 telas, sem captura realizada aqui.
- Arquivos reservados ao Claude e checkout irmão preservados. Parecer e continuação em [REVISAO_CODEX_HOJE_2026-11-13.md](REVISAO_CODEX_HOJE_2026-11-13.md). Claude deve revisar paridade, catálogo, abertura, fila/saúde e UI; depois commitar esta árvore local. Sem push ou publicação pelo Codex.

## iOS 0.18.0, plano novo nativo, Codex, 12/11/2026

- Branch recebida limpa `codex/ios-plano-novo`, base `4ddee67b83b5da3b3eabe979c2c321424c3fdc02`. Entrega só local, sem escrita em `.git`; Claude revisa e commita. Revisão desta entrega **PENDENTE**.
- `PlanoNovoView` nas entradas Perfil de treino e Plano: respostas atuais, mesmas perguntas/opções, prévia e confirmação preservando outras fichas e treinos feitos. Harbor, saúde condicionada ao consentimento e snapshot para recusar confirmação antiga.
- Gerador TS real empacotado pelo gerador iOS em `AnilhaCore/Resources/plan-engine.js`, executado offline pelo JavaScriptCore com JSON. Swift porta apenas linhas de `planChanges`; `plans` liberada na fila atômica. Nenhuma tabela/coluna/RPC/pacote novo. Versão **0.18.0**.
- Doze cenários fictícios com saída do gerador e escritas reais do site. Passaram **82 testes TS em 17 arquivos do CI iOS**, três geradores `--check`, lint, typecheck, build, Bash e diff. Falhas intermediárias corrigidas e registradas no parecer.
- Quatro métodos Swift preparados; `swift test` tentado, comando ausente. CI Apple, Release Swift 6/iOS 26, capturas, iPhone e sync real **PENDENTES**. Demo `plano-novo` na matriz de 30 telas, 60/120 PNGs esperados, não capturados aqui. E2E não executado.
- `propor_plano` pelo chat **PENDENTE**: também exige volume/avisos, argumentos e persistência/binding/undo de plano, além do gerador e das linhas. Chat aponta a entrada nativa; encaminhamento existente preservado.
- Parecer e roteiro em [REVISAO_CODEX_PLANO_NOVO_2026-11-12.md](REVISAO_CODEX_PLANO_NOVO_2026-11-12.md). Claude deve revisar JSContext, paridade, consentimento, snapshot, fila e preservação de treinos, executar CI Apple e commitar esta árvore. Sem commit, push ou publicação pelo Codex.

## iOS 0.17.0, análises e revisões por conta, Codex, 12/11/2026

- Branch recebida limpa `codex/ios-analises-sync`, base `e95b21f7d4ef613f20bcc746b2755a7f181edc9b`. Entrega só local, sem escrita em `.git`; Claude revisa e commita. Revisão desta entrega **PENDENTE**.
- `AnalysisSync`/`AnilhaCache` portam payload sem undo, fingerprint estável, push das mudanças e merge que preserva edição em voo e undo local com mesmo status. Cursor/hashes por conta, transação por página e limpeza existente na saída. Só `analysis:` e `review:`.
- `ContaStore` chama as RPCs existentes após `sync_pull`, com lotes/paginação, conta/geração e token fixado. Falha complementar não muda o aviso de sucesso da sync principal. Migração intacta, nada publicado, versão **0.17.0**.
- Adaptados versão/binding/exercises da revisão entre site e nativo. Corrigida leitura de estados incompletos nos cartões/caches PWA. Desfazer nativo só aparece com snapshot local.
- Passaram **80 testes TS em 16 arquivos do CI iOS**, três geradores `--check`, lint, typecheck, build e diff. Após ampliar estados incompletos, os **18 testes** dos dois arquivos afetados passaram novamente. Typecheck/lint finais passaram. Falhas intermediárias de shim do gerador e tipos corrigidas; aviso de import no bundle de fixtures permanece não impeditivo.
- Fixture do TS real com quatro payloads, quatro merges, seis ciclos e revisão. Quatro métodos Swift preparados. `swift test` tentado, comando ausente; CI Apple, Swift 6/iOS 26, iPhone e sync real **PENDENTES**. E2E não executado.
- Parecer e roteiro em [REVISAO_CODEX_ANALISES_SYNC_2026-11-12.md](REVISAO_CODEX_ANALISES_SYNC_2026-11-12.md). Claude deve revisar especialmente adaptação da revisão, fingerprints, edição em voo, conta/geração e isolamento da falha; depois commitar esta árvore. Sem commit/push pelo Codex.

## iOS 0.16.0, ficha manual e Ignorar, Codex, 12/11/2026

- Branch `codex/ios-ficha`, recebida limpa em `e39602b`, com chat `4dfa9f2`. Entrega local para revisão e commit do Claude. Revisão desta entrega **PENDENTE**.
- Nova ficha e Editar nativos, catálogo compartilhado com próprios, campos/padrões do PWA, mover/remover, desfazer pares separados e exclusão confirmada por lápides. `WorkoutAnalysis.fichaChanges` compartilhada e `routines` liberada na fila atômica. Snapshot de abertura preservado e conferido antes de salvar/apagar.
- Ignorar em foco e lista, alvo de 44 pt e acessibilidade pedida, persistido só no aparelho por conta/sessão. Restaura séries pendentes de `increase`/`decrease` com histórico e invalida seus rascunhos na mesma transação. Outros tipos guardam só o estado ignorado. Corrigida borda de `lastTimeFill` com cargas mais curtas que os valores.
- Avisos de volume reutilizam a porta existente, incluindo frequência e mudança de divisão. Aviso específico de frequência sem porta identificada **PENDENTE**. `nova_ficha` pelo chat continua no site.
- Demo `ficha-nova`, `ficha-editar` e sugestão na execução. Duas telas adicionadas à matriz anterior. Versão **0.16.0**. Vetores `routines.json` com 36 padrões, 7 escritas, 1 exclusão, 14 restaurações e 4 cenários da fila.
- Passaram 71 testes TS do CI iOS em 13 arquivos, dois novos repetidos após ampliar vetores, lint, typecheck, build, três geradores `--check`, Bash e diff. Falhas iniciais do gerador/typecheck corrigidas. Swift tentado e ausente neste Windows. Quatro métodos novos, CI Apple, capturas, iPhone e sync real **PENDENTES**. E2E não executado.
- Parecer em [REVISAO_CODEX_FICHA_2026-11-12.md](REVISAO_CODEX_FICHA_2026-11-12.md). Claude deve revisar atomicidade, snapshots, pares, paridade, persistência/rascunhos e acessibilidade antes de commitar. Continuar desta árvore local e base `e39602b`.

## iOS 0.12.0, chat nativo do Waltér, Codex, 12/11/2026

- Branch recebida limpa `codex/ios-chat`, base `d2f38d9`. Entrega só local, sem escrita em `.git`; Claude revisa e commita. Revisão desta entrega **PENDENTE**.
- Hoje abre `ChatWalterView`, com Harbor, mensagens, respostas rápidas, teclado, última mensagem, carregamento, erro, cota e sem rede. Mesmo `{messages}`/loop de quatro rodadas da função `agente` existente, Haiku e limite compartilhado. Nenhum servidor alterado.
- `AnilhaCore` com edição completa de ficha e substitutos. Contexto do PWA, frequência/retorno e saúde exclusivamente pelo consentimento `History.healthOn`. Conversa em memória por conta; limpeza/revogação invalida respostas pendentes e snapshots locais.
- Cartões antes/depois, volume/avisos e Salvar/Recusar/Desfazer pela fila da parte B. Extraída a transformação de linhas compartilhada com a parte C; bindings e desfazer bloqueiam substituição de edições posteriores.
- Gerar plano/criar ficha seguem pelo site com aviso explícito. Direções usam destinos do site; pedidos não atendidos ainda não são registrados pelo nativo na equipe, e a tela avisa. Sem tabela, coluna, RPC ou pacote novos. Versão **0.12.0**.
- Passaram 111 testes TS em 14 arquivos, incluindo o passo do CI iOS e testes do agente; três repetidos após ampliar vetores de teto e mudança nula. Geradores `--check`, lint, typecheck, build, Bash e diff aprovados. 25 vetores de ferramentas, 12 contextos e 10 escritas, gerados do TS real.
- Seis métodos Swift novos preparados. `swift test` tentado e ausente no Windows. CI Apple, Swift 6/iOS 26, iPhone e **print nativo ainda PENDENTES**. Demo `-demo chat` com proposta real local, matriz de 48/96 PNGs preparada; não confundir com captura executada. E2E/modelo remoto não executados.
- Parecer, limitações e roteiro em [REVISAO_CODEX_CHAT_2026-11-12.md](REVISAO_CODEX_CHAT_2026-11-12.md). Claude deve revisar fila/conflitos, porta/avisos/substitutos, privacidade durante requisição, teclado/fonte grande e capturas. Sem commit, push ou publicação pelo Codex.

## iOS 0.11.0, memória das análises, Codex, 12/11/2026

- Branch recebida limpa `codex/memoria-analise`, origem `493bde4`; entrega local, sem escrita em `.git`. Claude revisa e commita; revisão desta entrega **PENDENTE**.
- `memory` opcional na análise e revisão: três análises locais da ficha, avaliação, comentários da IA e operação/destino do ajuste, com limites e associação pelo catálogo. Sem SQL novo ou mudança do motor.
- Dica Waltér no foco nativo, foco PWA e cartão PWA, da última análise, até 21 dias e com exercício/linha da ficha conferidos. Demo nativa preparada; print PWA `artifacts/screens/211-foco-memoria.png`.
- Quinze vetores TS/Swift; passaram 61 testes TS do CI, geradores `--check`, lint, typecheck, build e E2E local novo com `.local/e2e-dist`. Falhas intermediárias e limites registrados no parecer.
- Swift tentado, ausente no Windows; teste Swift, CI Apple, captura nativa e iPhone **PENDENTES**. Servidores ampliados devem ser publicados antes dos clientes, após revisão/autorização. Nada publicado pelo Codex.
- Parecer, prompt, custos extras estimados e roteiro em [REVISAO_CODEX_MEMORIA_2026-11-12.md](REVISAO_CODEX_MEMORIA_2026-11-12.md). Revisões já guardadas mantêm o cache por versão da ficha.

## iOS 0.10.0, revisão da ficha com corridas, Codex, 12/11/2026

- Branch `codex/revisao-ficha`, base `f7ebee8`, arquivos interrompidos revisados/aproveitados; entrega só local, sem escrita em `.git`. Claude revisa e commita; nada publicado.
- Nova `revisao-ficha`, só admin via JWT/`is_admin`, cota compartilhada, Sonnet 5.5, `auto`, 8.000 tokens/120 s, sem repetição. Contexto permitido da ficha/plano/volume e corridas feitas/planejadas em 14 dias, projeção e alerta existentes; TS/Swift com seis vetores.
- Cartões PWA/iPhone com até três ajustes fechados, antes/depois, Aplicar/Recusar separados, desfazer protegido, cache por conta e versão com `updated_at` dos itens, uso/custo. LGPD com base legal a definir; iOS **0.10.0**.
- Análise Opus/Haiku inclui corridas em dois dias antes/depois; contrato aceita clientes antigos sem o campo. Corrigido timeout herdado dos clientes de 45 para 125 s, contra 120 s do Opus. Chat intacto no Haiku.
- Passaram geradores `--check`, lint, typecheck, build e diff; 55 testes TS do conjunto CI cobertos nas execuções descritas no parecer. Quatro E2E da análise e um novo da revisão passaram; revisão repetida após acabamento final. Só API/PGlite locais e `.local/e2e-dist`.
- Swift tentado, ausente no Windows; quatro testes Swift novos, paridade Apple, CI, iPhone e modelo real **PENDENTES**. Demo `revisao` na matriz, 46/92 PNGs esperados; print PWA `210-revisao-ficha.png` inspecionado. Revisão do Claude **PENDENTE**.
- Parecer, prompt/esquema, custos, falhas e roteiro em [REVISAO_CODEX_REVISAO_FICHA_2026-11-12.md](REVISAO_CODEX_REVISAO_FICHA_2026-11-12.md). Após revisão/OK, publicar funções ampliadas antes dos clientes; a análise v2 atual rejeita `running`. Sem SQL novo.

## iOS 0.8.0, Histórico, Codex, 12/11/2026

- Branch `codex/ios-historico`, origem `116ddd4`, recebida limpa. Entrega local; Claude revisa e commita por decisão do Caio sobre `.git`.
- `HistoricoView` com Treinos, Progresso, Semanas e Corpo, na ordem e com informações/vazios do PWA, Harbor e Swift Charts. Detalhe existente conserva Evolução e Análise.
- Porta do motor TS com 12 vetores de progresso/semanas/volume e 11 de corpo; cinco métodos Swift novos preparados. Peso/cintura criam, corrigem e apagam pela fila da parte B, com consentimento persistido por conta e RPCs existentes.
- `body_logs` incluída no pull/cache, replay versão 2 preservando pendências e negativa limpando saúde/fila. Sem mudança de esquema. Quatro abas registradas no roadmap; `TabView` intacta para o Claude integrar Hoje, Plano, Histórico e Você.
- Versão **0.8.0**, demo das quatro partes e matriz claro/escuro, 40 PNGs normais ou 80 com fonte grande. Capturas Apple ainda não executadas.
- Passaram os dois geradores `--check`, **45 testes TS do passo do CI**, lint, typecheck, build, Bash e diff. Swift tentado e ausente; CI Apple, paridade Swift, prints, aparelho e revisão do Claude **PENDENTES**. E2E não executados.
- Parecer, fontes, limites, ações fora do escopo e roteiro em [REVISAO_CODEX_HISTORICO_2026-11-12.md](REVISAO_CODEX_HISTORICO_2026-11-12.md). Continuar do checkout local, sem commit/push do Codex.

## iOS 0.7.0, calendário integrado, Codex, 12/11/2026

- Branch `codex/ios-calendario`, origem `814ea28`, recebida limpa. Entrega local para revisão e commit pelo Claude, conforme pedido do Caio sobre `.git`.
- Calendário mensal no PWA, com entradas em Histórico e Plano, e aba SwiftUI com Harbor. Força e corrida coexistem no dia, com pontos, seleção e detalhes. Decisão híbrida registrada no roadmap.
- Dados de `sessions`, `runs`, `external_plan_items`, `routines`, `plans` e `day_overrides`. As duas tabelas de corrida já passam pelo pull/cache nativo. Nenhuma mudança de esquema necessária.
- Função pura TS portada ao `AnilhaCore`, 15 vetores, dois métodos Swift novos. Projeção existente `projectDays`, sem `todayRec`; aviso de perna extraído da recomendação, com paridade. Importância vem do planejado externo.
- Lint, typecheck, build, 34 testes TS focados, gerador `--check`, sintaxe Bash e diff passaram. E2E mobile local aprovado, com ingestão CRUNNING, detalhes e quatro prints PWA, build isolada em `.local/e2e-dist`.
- `swift test` tentado, comando ausente. CI, Swift 6/iOS 26 e aparelho pendentes. Demo e CI esperam 34 PNGs normais ou 68 com fonte grande. Corrigido teste herdado incompatível com os tamanhos configuráveis do CI do Claude.
- Parecer em [REVISAO_CODEX_CALENDARIO_2026-11-12.md](REVISAO_CODEX_CALENDARIO_2026-11-12.md), com fontes, limites e falhas reais. Claude deve revisar projeção, avisos, sync, Swift, UI e capturas. Revisão mútua desta entrega **PENDENTE**.

## iOS 0.6.0, execução em foco e baralho no descanso, Codex, 12/11/2026

- Autor Codex. Branch recebida `codex/ios-execucao`, origem `1c96097`, iOS 0.5.0. Estado inicial com apenas `RestCards.swift` não versionado da execução interrompida, revisado e aproveitado. Entrega na árvore local para revisão e commit do Claude, conforme pedido do Caio sobre `.git`. Versão **0.6.0**.
- Foco como abertura padrão, com ficha, cronômetro pelo início persistido, prescrição grande, aquecimento, estado sem valor, ação circular e Ajustar. Lista a um toque, menu concentrado, exercícios recolhidos e painel fixo com controles únicos de carga e repetições. Esforço em quatro chips numa linha, com encerramento visual após escolha ou dez segundos. As operações existentes de treino/cache/fila sustentam a nova apresentação.
- Descanso com contagem, controles de 15 segundos, Pular, progresso e Jogar uma mão. Blackjack e poker de uma troca, cartas e naipes desenhados em SwiftUI, animação com Reduzir Movimento, nomes acessíveis e anúncio do resultado. Preferência local em `@AppStorage`, mão temporária em memória e fechamento pelo prazo absoluto, com feedback e Próxima série. Banca para em todo 17, inclusive macio. Lógica pura com gerador injetável no `AnilhaCore`.
- Correções de fonte do visual recebido. Cor global removida das raízes e primeiro plano `Tema.sobreMarca` centralizado no estilo preenchido compartilhado. Hoje destaca o treino ativo acima do planejado. Datas do histórico em pt-BR, título de Evolução único na demonstração e custo decimal em pt-BR nos dois clientes.
- **Ignorar sugestão está PENDENTE.** A parte B nativa carece da operação equivalente a `lastTimeUpdates` do PWA para restaurar todas as séries pendentes e invalidar seus rascunhos. Esse ponto foi interrompido e registrado conforme a regra de parar ao precisar alterar lógica de treino. O Caio recebeu essa dependência durante o trabalho. Parecer descreve a continuação e os testes necessários.
- Validações locais passaram com lint, typecheck, build, geradores `--check`, Bash pelo executável do Git e diff. **825 testes TS em 68 arquivos**, cinco checks da fixture, **oito E2E móveis em duas execuções** com saída zero. A segunda inclui a expectativa explícita de `0,0003395`. API/banco locais e `.local/e2e-dist` mantidos no fluxo dos E2E. Capturas PWA 05/06, 190/191 e 208/209 atualizadas na pasta ignorada `artifacts/screens`.
- Limites e falhas reais. A primeira tentativa E2E falhou antes dos cenários por `os.userInfo`, `uv_os_get_passwd` com `ENOMEM`. O preload temporário documentado no parecer forneceu um usuário sintético apenas à pasta temporária do tsx. O teardown aguardou servidores no Windows. Listeners e horários foram conferidos, e apenas os servidores da execução foram encerrados. Bash e Python estavam fora do PATH ou ausentes. Textos afetados por pipe Unicode do PowerShell foram corrigidos por patch UTF-8.
- **16 testes Swift novos, 46 métodos ao todo, preparados e ainda não executados.** `swift test` foi tentado e falhou por comando ausente. CI da nova árvore deve provar Swift 6, UI Apple e **60 PNGs esperados**, quinze telas em claro/escuro e `.large`/`.accessibility3`. Estados novos incluem lista, esforço, blackjack no meio da mão, poker com cartas seguradas e Próxima série. O prazo vencido da fixture passa pelo estado real do descanso. O workflow permite continuar archive diante de falha de captura, portanto conferir manifesto e imagens.
- Parecer completo em [REVISAO_CODEX_IOS_EXECUCAO_2026-11-12.md](REVISAO_CODEX_IOS_EXECUCAO_2026-11-12.md). Claude deve revisar especialmente estilo compartilhado, Swift 6, bindings/rascunhos, expiração e retomada do jogo, fonte grande em iPhone estreito, VoiceOver, notificações e aceite da parte B no aparelho. A ação Ignorar e a revisão do Claude desta entrega continuam **PENDENTES**.

## iOS 0.5.0, visual nativo e prints no CI, Codex, 12/11/2026

- Autor Codex. Branch recebida `codex/ios-visual`, origem `6491647`, checkout inicialmente limpo. Intenção de dar acabamento às telas SwiftUI e gerar evidência pública no simulador. Entrega na árvore local, com revisão e commit a cargo do Claude por instrução do Caio. Versão **0.5.0**.
- Hoje com cabeçalho, selo, disco do grupo e vidro do iOS 26. Treino com progresso e campos numéricos maiores, descanso com relógio escalável e controles de vidro. Resumo, Fichas, detalhe, Histórico e Entrar com hierarquia Harbor. Cores de grupos reproduzem a taxonomia do PWA. Fontes dinâmicas, rótulos acessíveis, alvos de 44 pt e tratamento de Reduzir Movimento/Transparência.
- Evolução mais compacta no iOS e PWA, com valor/delta na mesma linha e recordes junto do nome do exercício. Análise nativa agrupada em um cartão, próxima vez compacta e rodapé único de modelo, entrada/saída de tokens e custo estimado. No PWA, a prévia salva na Análise concentra “Na próxima vez” dos itens cobertos. Respostas antigas e itens sem prévia conservam a sugestão por exercício.
- Demonstração exclusivamente `#if DEBUG` com argumento `-demo tela`, dados fictícios em memória e controles sem interação. A raiz demonstrativa evita a abertura da conta. O construtor privado Debug evita o acesso ao armazenamento lazy de chaveiro e avisos, e o construtor normal inicializa os dois serviços imediatamente. O CI prepara **40 PNGs** com dez telas, claro/escuro e `.large`/`.accessibility3`, incluindo enquadramentos separados de Evolução e Análise. `Anilha-SwiftUI.zip` vai ao artefato do run e à Release `ios-build-N` do IPA. Captura e upload de evidência permitem continuação do archive quando falham.
- Validações locais passaram com lint, typecheck, build, **823 testes TS em 68 arquivos**, três checks novos da fixture e verificadores dos geradores, sintaxe Bash e diff. Depois dos ajustes de isolamento e data, **sete E2E móveis passaram em duas execuções conjuntas**, saída 0, incluindo os cartões, payload iOS, telas gerais e onboarding. O último conjunto inclui o rodapé acessível definitivo e capturas atualizadas.
- Falhas registradas no parecer. O teste visual geral esperava aquecimento de retorno já vencido em novembro. A data foi fixada apenas no teste. A primeira leitura da fixture no teste novo usou caminho relativo incorreto, corrigido. O teardown do Playwright aguardou os servidores no Windows, encerrados após conferir listeners e horários dos PIDs da execução. Capturas 208/209 atualizadas, também escuras e em fonte ampliada, em `artifacts/screens`, pasta ignorada pelo Git.
- Incidente na repetição conjunta. O Codex iniciou uma build normal em paralelo ao E2E e o bundle de `dist` foi substituído. Quatro testes tentaram OTP no host de produção, todos bloqueados com `net::ERR_NETWORK_ACCESS_DENIED`, status `-1`, conforme os quatro traces. A saída do build/preview Playwright passou a `.local/e2e-dist`. O parecer registra cenário, evidência sanitizada e a repetição sequencial.
- Swift está ausente neste Windows. `swift test` não iniciou. Compilação Swift 6, apresentação Apple, VoiceOver, captura `simctl`, archive e ZIP remoto dependem do próximo CI. Os comandos e APIs foram conferidos em documentação Apple, e o script guarda a ajuda do Xcode efetivo no ZIP. Esta entrega ainda está somente no checkout.
- Parecer completo em [REVISAO_CODEX_IOS_VISUAL_2026-11-12.md](REVISAO_CODEX_IOS_VISUAL_2026-11-12.md). Claude deve revisar especialmente o isolamento Debug, serviços sob demanda, `@ObservationIgnored`, Swift 6, enquadramento dos PNGs, os dois tamanhos de texto e a apresentação de análises antigas. Revisão do Claude desta entrega e da C.2 continuam **PENDENTES** até registro efetivo.

## iOS Parte C.2, evolução do treino, Codex, 12/11/2026

- Autor Codex. Branch recebida `codex/ios-analise`, origem `4498035f119ac79036c857e28a6e9b71426de684`, checkout inicialmente limpo. Intenção de mostrar evolução local e ampliar a análise no padrão da referência CRUNNING. Versão **0.4.1**. Caio informou revisão/push da parte C pelo Claude e build 4 em execução no CI. A revisão do Claude de **C.2 está PENDENTE**. Entrega somente local, com commit/push a cargo do Claude conforme pedido expresso do Caio sobre `.git`.
- Evolução grátis e offline antes da IA no iOS e PWA, com séries lado a lado, esforço, última vez em qualquer ficha, carga máxima, melhor série na mesma carga, volume e máximos simples pessoais. Séries feitas antes e depois de troca permanecem visíveis. Aquecimentos aparecem, comparações/recordes usam trabalho. Primeira ocorrência é base, tempo usa segundos e volume indisponível. Funções puras TS portadas ao Swift, com **14 vetores**.
- Contexto permitido agora inclui até cinco ocorrências do exercício, dias atrás, melhor série, volume e `next` do motor real, sem gravar. A prévia usa a ficha disponível ao analisar e a semana do dia analisado, condição mostrada no cartão. Data futura, edição da ficha e novos treinos podem mudar a abertura real. Ausência de base ou associação segura resulta em nulo. Histórico futuro fica fora do retrato.
- Saída estrita com `avaliacao` fechada, `summary`, até três `points`, comentários `proximaVez` por slot e um ajuste `series`, `repeticoes` ou `trocar`. Números da próxima vez vêm do `next` guardado. Comentário com numerais é ocultado. Mantidos Salvar/Ajustar/Recusar e desfazer. Respostas antigas abrem sem inventar campos novos.
- Função devolve modelo e tokens informados pela API em `usage`, guardados localmente e exibidos junto do custo estimado. Mesma tabela local da parte C, US$ 0,10/0,50 por milhão. Cenário sintético com oito exercícios, cinco ocorrências e prévia, três anteriores da ficha e 500 tokens de saída estima **US$ 0,0008459**. Não houve chamada ao modelo ou contagem remota.
- Validações reais locais passaram com lint, typecheck, build, geradores/`--check`, **820 testes TS em 67 arquivos**, **28 testes focados** e **cinco E2E móveis**, inclusive repetição após revisão visual. Dez casos confrontam `next` com as séries gravadas ao abrir pelo motor. `git diff --check` passou. Falhas intermediárias de fixture/artefato e `EPERM` no primeiro E2E, diagnóstico e limpeza dos servidores estão no parecer.
- `swift test` não iniciou porque Swift está ausente neste Windows. **Três métodos Swift novos, 30 preparados ao todo**, ainda não executados nesta intervenção. CI inclui os casos novos antes do archive. Compilação Swift 6/iOS 26, migração sobre 0.4.0, Dynamic Type, VoiceOver e aceite no iPhone continuam pendentes. A build 4 da parte C informada pelo Caio não comprova C.2.
- Nenhuma coluna, RPC, tabela, migração ou entidade SwiftData nova foi necessária. Arquitetura, política de sync e descrições factuais de privacidade atualizadas. Revisão jurídica da parte C continua pendente. Produção, modelo real e publicação dependem do fluxo autorizado pelo Caio.
- Parecer completo, prompt e esquema novos, estimativa, falhas e roteiro estão na seção **Parte C.2** de [REVISAO_CODEX_ANALISE_2026-11-12.md](REVISAO_CODEX_ANALISE_2026-11-12.md). Claude deve revisar especialmente a porta nativa, os vetores, o contrato novo, as condições da previsão, o rodapé e compatibilidade das análises antigas, depois commitar a árvore local conforme combinado.

## iOS parte C, análise do treino, Codex, 12/11/2026

- Autor Codex. Branch recebida `codex/ios-analise`, base `c8a90b9`, checkout inicialmente limpo. Intenção: análise do Waltér após concluir o treino, também no detalhe do PWA. Versão **0.4.0**. Conforme pedido do Caio: sem escrita em `.git`, branch nova, commit, push ou produção; Claude revisa e commita. Referência CRUNNING somente lida; Treinapp não alterado.
- Nova função **`analise-treino`**, modelo `claude-haiku-5-5`, mesmo segredo Anthropic, **`verify_jwt = true`**, verificação adicional do usuário e as RPCs existentes `agent_begin_turn`/`agent_end_turn`. Mesmo limite diário do chat, sem quota nova. Contrato gerado, validado antes de reservar uso, ferramenta estruturada única, timeout e SDK sem repetição automática. Sem chave usada ou chamada real ao modelo. **Nenhuma migração SQL, tabela ou RPC nova necessária.**
- Contexto puro TS portado ao Swift com cinco vetores: números planejados/feitos, aquecimento, pulos/trocas, esforço, até três anteriores da mesma ficha, semana/foco/leve e regra aplicada. Lista permitida exclui dados pessoais, notas/motivos livres e saúde mesmo com consentimento. Nomes só do catálogo; personalizado vira rótulo genérico. Retratos numéricos e regra são metadados locais; sem retrato antigo usa vazio/`unknown`, sem inventar a carga planejada.
- Saída: resumo, até três pontos e no máximo uma operação `series`, `repeticoes` ou `trocar`. Carga inicial fora desta fase porque as ferramentas atuais não a gravam. Ajuste inválido é descartado; narrativa válida aparece. PWA usa `executeTool`/`applyProposal`; Swift porta associação de linhas e limites, mais avisos de volume do motor com 36 vetores. Salvar vai pelo outbox normal da parte B; antes/depois, Ajustar, Recusar e desfazer persistente com proteção de revisão.
- No iOS, conclusão e marca pendente são atômicas; com rede analisa em seguida, offline aguarda reconectar/primeiro plano, com Analisar agora. Tentativa enviada e interrompida exige repetição explícita. Resposta local e estado do cartão não fazem parte do sync. Reabrir resposta guardada não chama o modelo. Falha de disco guarda resposta em memória para tentar persistir; sem idempotência remota, perda da resposta na rede ou outro aparelho pode consumir outra chamada.
- Bug herdado reproduzido e corrigido em `src/agent/apply.ts`: exercícios repetidos em posições distintas podiam trocar posição/metadados ao salvar uma edição em outra linha. Teste falhou antes e passou depois de ordenar por posição e ID. Não muda regras de progressão.
- LGPD, política pública, arquitetura e política de sync atualizadas. Base legal do assistente/análise **a definir**, sem mudar `TERMS_VERSION`. Estimativa offline pela tabela local Haiku: cerca de **4.393 tokens de entrada + 300 de saída = US$ 0,0005893** para oito exercícios e três anteriores; não é medição do provedor.
- Validações finais: geradores e `--check`, lint, typecheck, build, **806 testes TS em 66 arquivos**, **quatro E2E móveis locais** e `git diff --check` passaram. E2E repetido após os ajustes finais, saída 0 em ambas as execuções; detalhes no parecer. `swift test` não iniciou porque Swift não está instalado neste Windows. **Sete métodos Swift novos, 27 no total, preparados e ainda não executados.** CI mantém Swift antes do archive e inclui E2E da análise. Sem prova nova de CI, runtime Apple, IPA ou aparelho.
- Parecer completo, prompt/esquema, custos, falhas e roteiro: [REVISAO_CODEX_ANALISE_2026-11-12.md](REVISAO_CODEX_ANALISE_2026-11-12.md). Caio informou que a build 3 da parte B passou com os 20 testes Swift, ainda sem teste no iPhone; isso não valida esta parte C. Claude deve revisar o diff, especialmente Swift 6/SwiftData sobre 0.3.0, rede/conta, contrato estrito, filas/desfazer, avisos e bug dos repetidos. Revisão do Claude desta entrega: **PENDENTE**. Não aplicar/publicar nada até o OK do Caio; ordem no parecer: revisão/CI, decisão jurídica, nenhum SQL novo, função autenticada, depois clientes e aceite conjunto no aparelho.

## iOS etapa 3B, executar ficha e enviar, Codex, 12/11/2026

- Autor Codex. Branch recebida `codex/ios-treino`, base `c32ca5b`, checkout inicialmente limpo. Intenção: treino offline e gravação na conta do PWA. Por pedido expresso do Caio: sem escrita em `.git`, branch nova, commit ou push; Claude revisa e commita. Sem produção, migração, coluna/RPC nova ou publicação. Versão **0.3.0**.
- Política documentada antes de gravar em [POLITICA_SYNC_IOS.md](POLITICA_SYNC_IOS.md): push aceita carimbo igual (`<=`); pull preserva só pendência estritamente maior; ACK protege edição durante envio; lápides, `sync_ids` e horizonte de retenção. Substituída a limpeza total da parte A por reconciliação que preserva fila. `records` entra no pull com releitura versionada e cursor anterior preservado para retenção.
- Entrega: iniciar/retomar em Hoje e Ficha, séries ordenadas, aquecimento, sugestão/última vez, ajuste rápido e entrada numérica, rascunho único persistente, esforço, bi-set, trocar/mover/pular exercício, descanso por relógio salvo, aviso local com autorização e cancelamento, concluir com planejado/feito e reabrir resumo no Histórico. SwiftData confirma linhas/fila e conclusão/recordes atomicamente. Envia em lotes pela RPC existente, depois puxa. Disparos: concluir, abrir/primeiro plano, atualizar e reconectar. Saída com pendência/rejeição avisa e pede confirmação.
- Motor portado por decisões numéricas do TS, incluindo progressão, pré-preenchimento, aquecimento, retorno usado pela tela, semana leve aceita, bi-set, editor, ordem e recordes. Vetores em `training.json`; `session.json` vem das funções reais de gravação do PWA com dados fictícios. Catálogo inclui metadados necessários, sem regra nova no TS. CI mantém `swift test` antes do archive e passa o JSON emitido pelo Swift ao E2E local.
- Validações reais: gerador/`--check`, lint, typecheck, build, **791 testes TS em 64 arquivos** e **1 E2E móvel local** passaram. Após ampliar vetores, os **4 testes de artefatos** passaram novamente. `git diff --check` passou. `swift test` não iniciou porque Swift não existe neste Windows. **20 métodos Swift preparados, não executados**. E2E Windows usa fixture de contrato gerada pelo PWA; o payload executado pelo Swift depende do CI, ainda não observado.
- Falhas registradas no parecer: IDs iniciais incorretos no gerador e erros de tipagem corrigidos; primeira tentativa E2E esperava indicador ausente no Histórico, corrigida. Runner Windows aguardou servidores após resultado; somente os PIDs conferidos nas portas locais desta execução foram encerrados, e a segunda execução terminou com saída 0. Sem Xcode, novo IPA, teste visual ou execução no iPhone. O sucesso da 0.2.0 foi informado pelo Caio, não valida esta 0.3.0.
- Parecer completo, achados, comandos, fontes, limites e roteiro de aceite: [REVISAO_CODEX_IOS_TREINO_2026-11-12.md](REVISAO_CODEX_IOS_TREINO_2026-11-12.md). Claude deve conferir especialmente compilação Swift 6/concorrência, migração sobre 0.2.0, fila/ACK/horizonte, troca após série feita, paridade e notificações. Revisão do Claude desta entrega: **PENDENTE**. Etapa 3 só aceita depois de concluir offline, fechar/reabrir, enviar sem duplicar e comparar no PWA no aparelho.

## iOS etapa 3A, login e consulta, Codex, 12/11/2026

- Autor Codex. Branch recebida `codex/ios-login`, base `fec24fc`, checkout inicialmente limpo. Intenção: entrar por código e consultar dados reais/offline, sem gravação de treino. Por instrução expressa do Caio: sem criar branch ou escrever em `.git`; Claude revisa e commita. Tudo só neste checkout, sem produção, publicação ou push.
- Entrega: Supabase Swift **2.55.6 exata**, confirmada na release oficial; OTP `.email`; sessão no Keychain com checagem de persistência e saída local offline que sela o armazenamento do cliente antigo. Configuração gerada da `.env.production`, somente URL e chave publicável. Pull com token fixado por chamada, paginação, cursor atômico, lápides, isolamento por conta e recuperação por `horizon` uma vez por ciclo. SwiftData das onze tabelas pedidas, sem outbox ou `sync_push`.
- Hoje com plano/rotação e planejado separado do realizado; Fichas com prescrição e carga anterior; histórico curto com origem CRUNNING; começar desligado. Catálogo de **92 exercícios** e taxonomia gerados do TS; **15 vetores de plano e 44 de projeção** para paridade Swift. Pacote local com produtos `AnilhaCore` e `AnilhaCache` e testes SwiftData em memória. CI gera os recursos e roda testes TS/Swift antes de archive.
- Revisão estática da prova do Claude: faixas com meia-risca estavam fora do alcance do verificador, agora estendido a Swift; URL completa deixava parâmetros visíveis, agora só confirmação genérica. Nenhum vazamento real observado. O relato anterior de instalação vem do Caio, não de uma nova execução do Codex.
- Validações reais: gerador e `--check`, lint, typecheck, build e **53 testes TS em 5 arquivos** passaram. `git diff --check` passou. `swift test --package-path ios/AnilhaCore` não iniciou: `swift` ausente no Windows. **11 métodos Swift escritos, não executados**. Sem login real, runtime Apple, UI visual, CI ou validação de produção nesta intervenção.
- Parecer completo, fontes oficiais, comandos e roteiro: [REVISAO_CODEX_IOS_LOGIN_2026-11-12.md](REVISAO_CODEX_IOS_LOGIN_2026-11-12.md). Claude deve revisar compilação/concorrência, Keychain, cache/cursor, saída durante refresh, paridade e telas; obter prova no CI e no aparelho. Revisão do Claude desta entrega: **PENDENTE**.
- Limites: Hoje é agenda/rotação, não o recomendador completo de fadiga. Reconstrução após lápides purgadas pode deixar cache parcial se a rede cair; novo pull retoma. Saída apaga a sessão local, sem prometer revogação remota ou afetar o PWA. Parte B, conflitos e escrita continuam pendentes. Dependências transitivas do SPM ainda precisam da resolução real no Mac; nenhum lockfile foi inventado.

## Troca com o CRUNNING publicada, Claude, 12/11/2026

- Revisão do Claude das correções do Codex (lápide mínima, limites, versão no GET): **aprovada**. Conferi o código e os 4 testes novos; 787 testes passando no relato do Codex.
- Publicação autorizada pelo Caio ("Pode publicar"):
  1. Migração `troca_crunning` aplicada no Supabase de produção (projeto `anilha`), com o conteúdo de `20261112000021_troca_crunning.sql`. Conferi depois:
     - as 2 tabelas e as 6 colunas novas existem;
     - `crunning_exchange` só é executável pelo `service_role`;
     - `authenticated` não lê `crunning_tokens` nem grava em `external_plan_items`;
     - `synced_tables()` tem 14 tabelas.

     Advisor de segurança sem item novo fora do padrão já aceito no projeto.

  2. Função `troca-crunning` v1 publicada com `verify_jwt = false`. `index.ts` e `core.ts` são idênticos ao repositório. **`engine.generated.ts` foi publicado com a formatação compactada** (o mesmo código, sem comentários e sem a linha `new Map(...)` sem efeito). Ele só serve ao `GET /forca`, que o CRUNNING ainda não chama: republicar o arquivo exato do repositório antes da etapa 4.
  3. Teste de fora, sem token válido:
     - `OPTIONS` responde 204;
     - sem token, ou com token falso bem formado, responde 401 `{"erro":"token"}`. O token falso vai até o banco e volta recusado: a função alcança o banco.
  4. Merge desta branch na `main` (contrato e implementação). A Vercel publica o site com Você > Conexões > CRUNNING.
- Pendente: teste de ponta a ponta com o Caio (gerar token, colar no CRUNNING 0.17.0, corrida nova, lápide e planejados). A tela de juntar duplicata continua pendente.

## Troca com o CRUNNING, Codex, 12/11/2026

- Continuação após revisão do Claude, autor Codex, 12/11/2026, mesma branch `codex/troca-crunning` e base `03dc305`, preservando todo o diff sem commit. Intenção: corrigir a lápide mínima e aplicar limites do contrato esclarecido. Segundo retorno do Caio, revisão inicial de segurança/RLS/grants/token/limite aprovada pelo Claude; revisão destas correções **PENDENTE**.
- Correção: `core.ts` valida lápide só por UUID, ISO e `apagado === true`, descartando os outros campos; migração 21 usa UPDATE da corrida existente da conta com versão estritamente mais nova. Ausente/antiga/igual conta em `ignorados`, aceita preserva dados e atualiza os relógios; reenvio completo mais novo restaura a corrida. Distância de 5 a 300.000 m e duração até 172.800 s validadas antes da RPC. GET ausente/1 aceito e outra versão 400, confirmado por teste.
- Evidência: novos testes reproduziram cinco falhas antes da correção; após ela, 14 testes da troca e suíte completa de **787 testes em 63 arquivos** aprovados. Lint, typecheck e build passaram; typecheck inicialmente acusou tipagem das consultas dos testes novos, corrigida. E2E da troca pelo `playwright.node.config.ts`: **um cenário móvel aprovado, saída 0**, `1 passed (1.9m)`. Encerramento voltou a aguardar servidores; somente os dois desta execução nas portas 54329/4173 foram conferidos e encerrados, então o runner terminou. Tudo com dados fictícios e banco/API locais, sem validação de produção.
- Parecer atualizado em [REVISAO_CODEX_TROCA_2026-11-12.md](REVISAO_CODEX_TROCA_2026-11-12.md), seção de correção após revisão. Claude deve conferir lápides, contadores, limites e regressões, depois fazer commit quando autorizado. Sem escrita em `.git`, commit, push ou acesso à produção nesta continuação.

Registro da entrega inicial, anterior a esta correção:

- Autor Codex. Branch `codex/troca-crunning`, base `03dc305`, checkout inicialmente limpo. Intenção: implementar o lado Anilha da etapa 2 e a base da 4 conforme o contrato do Claude, que permanece sem alteração.
- Entrega local: migração 21; tokens pessoais somente como SHA-256, RPCs e limite transacional; planejados externos com RLS de leitura e sync/Dexie/exportação; três rotas da Edge Function e do servidor local; Você > Conexões > CRUNNING; origem no histórico; regras existentes com planejado importante e motivo explícito; projeção de força pelo motor reutilizado; LGPD sem mudar versão dos termos.
- Detecção de duplicata com testes entregue, sem alteração automática. **Tela para sugerir/juntar com confirmação pendente**, conforme a alternativa autorizada no pedido. Até lá, duplicatas podem contar duas vezes. Revisão do Claude desta implementação: **PENDENTE**.
- Parecer completo, auditoria do contrato, decisões, limites e roteiro em [REVISAO_CODEX_TROCA_2026-11-12.md](REVISAO_CODEX_TROCA_2026-11-12.md). Conferir especialmente a falta de timestamp nos retratos planejados, versão no GET/erros, limites existentes de `runs`, janela e interpretação de parcial.
- Validações reais: lint, typecheck e build passaram; **781 testes em 63 arquivos passaram** com um worker. E2E local ampliado passou com `npx playwright test -c playwright.node.config.ts tests/e2e/crunning.spec.ts`. Inclui token, POST/PUT/GET, chegada ao histórico/IndexedDB e preservação após revogar. O comando normal falhou no `tsx` (`uv_os_get_passwd`/`ENOMEM`); alternativa reproduzível versionada em `scripts/local-api-node.mjs`. Limpeza dos servidores desta execução necessária após o resultado do Playwright, descrita no parecer.
- Para o Claude testar o outro app: `node scripts/local-api-node.mjs --port 54321 --seed` e `npm run dev:web`; base `http://127.0.0.1:54321/functions/v1/troca-crunning`. Token deve ser gerado pela tela e mantido fora de logs/arquivos. Regenerar `engine.generated.ts` com `node scripts/build-crunning-engine.mjs` se mudar a projeção ou suas dependências.
- Sem CLI Supabase/Deno, produção, iPhone ou execução real do CRUNNING. Sem subagentes. Tudo só nesta pasta e sem escrita em `.git`, commit, push, merge ou publicação, por instrução expressa do Caio; Claude revisa e commita.

## Publicação sem vídeos, Codex, 12/11/2026

- Branch `claude/ios-prova-instalacao`, base `7d6018c`. Preservadas as alterações locais da auditoria. Caio informou que o Claude revisou e aceitou as correções anteriores; esta nova intervenção aguarda revisão do Claude.
- Removidos os dois MP4s públicos e os 14 WAVs de `marketing/video/**/assets/sfx/`. Mantidos os três WebPs de mídia conferidos pelo Claude. Pastas de sons ignoradas até haver origem e licença documentadas; reposição local para renders explicada em `SETUP.md`.
- Landing com pôster responsivo em `<picture>`, mesmas proporções, sem reprodução, controles ou transcrição. Instalação preservada. Workflow de checagem de vídeos somente manual enquanto o catálogo estiver vazio.
- Lint, typecheck e build passaram. E2E da landing: seis cenários passaram via `npx playwright test -c .local/auditoria-publico/landing.config.ts tests/e2e/conheca.spec.ts`, saída 0. Comando normal falhou antes dos testes no `tsx` com `uv_os_get_passwd`/`ENOMEM`. A alternativa atualizou os 35 módulos temporários das fontes atuais; API e banco locais, sem produção. Encerramento dos dois servidores exigiu limpeza dos processos desta execução.
- Parecer atualizado em [REVISAO_CODEX_REPO_PUBLICO_2026-11-12.md](REVISAO_CODEX_REPO_PUBLICO_2026-11-12.md), com falhas e detalhes da alternativa. MP4s e WAVs resolvidos por remoção; RepDB e nome nos textos legais seguem para revisão jurídica do Caio. Retrato sem histórico anterior e validação iOS seguem pendentes.
- Claude deve revisar este novo diff, pôsteres nas duas larguras, instalação e remoções. Tudo somente neste checkout, sem commit, remoto, push ou publicação, conforme pedido do Caio.

## Auditoria antes da publicação, Codex, 12/11/2026

- Autor Codex. Branch `claude/ios-prova-instalacao`, base `7d6018c`, checkout inicialmente limpo e sem remoto. Intenção de revisar o retrato público e a prova iOS do Claude.
- Parecer completo em [REVISAO_CODEX_REPO_PUBLICO_2026-11-12.md](REVISAO_CODEX_REPO_PUBLICO_2026-11-12.md), com achados, evidências, decisões, comandos e limitações.
- Correções na árvore de trabalho para a fixture de origem pessoal, agora com valores sintéticos, e seus consumidores. Refeitas 39 capturas PNG de marketing e 20 WebPs públicos. Retirada uma captura histórica complementar que associava identificação ao estado de treino. Atualizados registros históricos e o caractere que impedia o lint no roadmap.
- Workflow iOS agora verifica o status do archive e inclui a fonte do ícone no filtro de push. Swift e configuração receberam revisão estática. A compilação macOS continua pendente.
- Validações reais com lint, typecheck, build, 764 testes em 60 arquivos e sete cenários locais de captura aprovados. Varredura das duas árvores, 82 imagens iniciais, doze páginas do PDF e amostra dos dois MP4s. O parecer registra as falhas de instalação, de inicialização do tsx e a recuperação temporária usada na coleta.
- Pendências antes da publicação incluem os MP4s ainda com capturas antigas, direitos dos WAVs/trilha, distribuição RepDB, identidade pública nos textos legais e novo retrato Git sem os commits que conservam os dados anteriores. Proposta sobre a agenda semanal registrada no parecer.
- Revisão das correções aceita pelo Claude, conforme informado pelo Caio nesta continuação. A intervenção sem vídeos acima ainda aguarda revisão. Alterações locais sem commit, conforme pedido do Caio.

O registro anterior a 11/11/2026 (com as auditorias, revisões e pendências daquela fase) ficou no repositório privado de arquivo, junto com o histórico de commits. Este repositório público começa de um retrato limpo da `main` em `7c1c25b`.

## Prova de instalação do app iOS, Claude, 11/11/2026

- Autor: Claude, a pedido do Caio. Branch `claude/ios-prova-instalacao`, a partir do retrato público.
- Entrega:
  - `ios/project.yml` (XcodeGen): app `Anilha`, bundle `io.github.caiosmiderle.anilha`, iOS 26, Swift 6, só iPhone, **sem extensão**.
  - `ios/App`: `Tema.swift` com os tokens do Harbor UI em claro e escuro; `HojeView` com uma ficha **fictícia** e o botão de começar desligado; `SobreView` com versão, build e identificador; `onOpenURL` para `anilha://`.
  - `ios/Suporte/App-Info.plist`: registra o esquema `anilha`.
  - `.github/workflows/ios.yml`: Mac do GitHub, Xcode estável mais novo, ícone 1024 gerado pelo `sips` a partir de `public/icon-512.png`, `xcodegen`, archive sem assinatura, `.ipa` como artefato e Release `ios-build-N`.
- Validações: nenhuma compilação ainda. Este Windows não tem Xcode, e o workflow só roda depois que o repositório público existir no GitHub.
- Aceite (no aparelho, pelo Caio):
  1. instalar pelo Sideloadly com o mesmo Apple ID do CRUNNING;
  2. anotar quantos App IDs foram gastos e se o limite de 3 apps foi atingido;
  3. abrir `anilha://teste` no Safari;
  4. conferir claro/escuro, o maior Dynamic Type e o contraste.
- Pendências conhecidas: o ícone 512 ampliado para 1024 pode sair borrado; trocar por um 1024 próprio depois.
- Revisão pelo Codex: **PENDENTE**.

## Repositório público a partir de retrato limpo, Claude, 11/11/2026

- Autor: Claude, a pedido do Caio. Origem: `main` do repositório privado em `7c1c25b` ("Waltér aberto para todas as contas, com o mesmo limite diário"), exportada sem histórico.
- Motivo: o Caio decidiu tornar o Anilha público para o CI de macOS do app iOS ser gratuito. Abrir o repositório antigo publicaria o histórico inteiro, inclusive arquivos apagados.
- Ficou de fora, com o motivo:
  - todo o estudo de um app de terceiros feito em outubro (documentos em `docs/`, `docs/agents/` e evidências em `docs/evidence/`): análise de produto de outra empresa não vai para repositório público;
  - o registro antigo deste arquivo e as instruções antigas do `CLAUDE.md`: citavam esse estudo e caminhos locais do computador do Caio.
- Mantido e conferido:
  - `.env.production` só tem valores públicos por natureza (URL do Supabase, chave publicável e chave pública VAPID), que já vão no JavaScript do site. O acesso é controlado por RLS.
  - Os `.env` de desenvolvimento e de teste apontam para a API local.
  - E-mails no código são de teste ou o remetente público.
  - `src/content/media.json` lista as imagens do RepDB no bucket público, com a atribuição exigida. É o mesmo conteúdo que já vai no JavaScript do site. **Pendente para a revisão jurídica** que o Caio vai fazer de uma vez: a licença gratuita do RepDB proíbe republicar como dataset ou API.
  - As evidências restantes em `docs/evidence/` são testes de fumaça e capturas do app com dados de exemplo.
- Validação: varredura por padrões de chave (Anthropic, Resend, Google, Supabase secret, JWT, chaves privadas) na árvore exportada, sem achados. No repositório antigo, a mesma busca em `git log --all -p` também não achou nada. Sem build nem testes nesta intervenção: só remoção de documentos e troca de três arquivos de texto.
- Ações do Caio, fora do alcance dos agentes:
  1. renomear o repositório privado atual para o nome de arquivo;
  2. criar o repositório público `anilha` e enviar este retrato;
  3. religar o projeto da Vercel ao repositório novo e conferir domínio e variáveis.
- Revisão pelo Codex: **PENDENTE**. Conferir se algo do repositório antigo ainda faz falta aqui e se sobrou algum dado pessoal.
