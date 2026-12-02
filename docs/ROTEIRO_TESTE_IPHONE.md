# Roteiro de teste do Anilha no iPhone

O CI compila, roda os testes e tira prints no simulador, mas não usa o seu iPhone nem a sua conta. Tudo aqui está **não verificado** até você fazer o roteiro e me contar o resultado. Um print de cada problema resolve quase tudo. Não precisa fazer tudo de uma vez: cada bloco é independente.

O que já foi automatizado, e o resultado, está no fim deste arquivo e no `PROGRESSO.md`.

## 0. Instalar

1. Baixe o `.ipa` mais recente (link no `PROGRESSO.md`, seção Feito).
2. Sideloadly no PC, iPhone no cabo, mesmo Apple ID do CRUNNING, instalar por cima. Os dados ficam.
3. Abra o app. Se pedir, entre com a mesma conta do site.

## 1. Hoje (5 minutos)

1. A aba Hoje mostra o treino do dia (o mesmo do site), a semana com halteres de força e as corridas do CRUNNING.
2. "Falar com o Waltér" abre a conversa **no app** (não no site).
3. Calendário: abra pelo Hoje. Os dias com musculação e com corrida batem com o site.

## 2. Treino de verdade, na academia

1. Comece o treino do dia. A tela de foco mostra um exercício por vez, com poucos botões, tempo do treino e a dica do Waltér quando houver.
2. **Sugestão do motor:** no exercício com sugestão ("Subir para ..."), toque em **Ignorar**. A sugestão some só nesse exercício e, se era subir ou descer carga, as séries voltam para os valores da última vez. Feche o app e abra de novo: continua ignorada.
3. Faça uma série, toque em concluir, marque o esforço.
4. **Descanso com baralho:** no descanso, abra o jogo. Teste blackjack e pôquer:
   - as cartas são distribuídas e viram, as fichas descontam a aposta, aparece o resultado (verde, vermelho ou empate) e o celular vibra;
   - **feche a mesa no meio de uma mão**, faça a próxima série e abra o jogo no próximo descanso: a mão, as fichas e o histórico continuam de onde pararam;
   - teste no modo escuro (Central de Controle) e com o iPhone sem internet.
5. Termine o treino. O resumo aparece; abra a **análise** (para a sua conta é o Opus; demora até 2 minutos).
6. Confira no site que o treino chegou igual (cargas, repetições, esforço).

## 3. Sem internet (5 minutos)

1. Ligue o modo avião.
2. Faça uma série de um treino ou edite uma ficha (bloco 5).
3. O app mostra que há mudanças esperando. Nada some.
4. Desligue o modo avião, espere uns segundos e confira no site: a mudança chegou uma vez só.

## 4. Chat do Waltér

1. Peça: "quero descansar dois minutos na puxada". Ele mostra a proposta com antes e depois.
2. **Salvar**: a ficha muda (confira no Plano e no site). **Desfazer**: volta.
3. Peça uma ficha nova inteira ou um plano novo: ele avisa que isso ainda é pelo site.
4. Sem internet, o chat avisa e não perde o que você escreveu.

## 5. Plano e fichas

1. Aba Plano > Semana: os próximos dias com a ficha de cada um, igual ao site. Mude de semana com as setas.
2. Fichas > **Nova ficha**: nome, divisão, exercícios pelo catálogo, séries, repetições e descanso. Salve e confira no site.
3. Abra uma ficha > **Editar**: reordene, remova um exercício, mude o descanso. Salve, confira no site.
4. Apague uma ficha de teste (pede confirmação).
5. **Exercícios** (botão no canto do Plano): busca, filtro por grupo e "só máquinas"; abra um exercício e veja "como fazer" com as imagens; cadastre um exercício próprio e use numa ficha.

## 6. Você

1. Perfil de treino: suas respostas aparecem; mude o modo retorno e confira no site.
2. Ajustes de conta e sair/entrar de novo: os dados voltam.

## 7. Histórico e progresso

1. Histórico: treinos, progresso, semanas e corpo, como no site.
2. Abra um treino antigo: as séries batem com o site.

## 8. No site (computador ou celular)

1. **Corridas repetidas** (Histórico > aviso "corridas repetidas", quando houver): juntar, desfazer e "não é repetida".
2. **Seus dados:** exportar (baixa um arquivo com tudo) e, só se quiser de verdade, apagar a conta.

## 9. Versão 0.23.0: tela bloqueada, lembretes e voltar exercício (10 minutos)

**Antes de instalar:** esta versão traz uma extensão (a da Live Activity). Na conta gratuita ela gasta um App ID a mais e pode contar como mais um app no limite de 3 apps instalados por fora. Com o CRUNNING (que também tem extensão), pode passar do limite. Se o Sideloadly ou o iPhone reclamar de limite, instale o `Anilha-sem-extensao.ipa` da mesma Release: é o mesmo app, só sem a Live Activity. Não use a opção do Sideloadly de remover extensões nem troque o Bundle ID.

1. **Live Activity:** comece um treino e bloqueie o iPhone. Aparece o cartão com o exercício, "Série X de Y" e a carga e repetições alvo.
2. Desbloqueie, registre uma série e bloqueie de novo: o cartão mostra "Descanso" com o tempo contando para trás e a barra andando, sem abrir o app. Quando o tempo acaba, o cartão troca para "Hora da série" e chega o aviso de fim de descanso (os dois juntos).
3. No iPhone com Dynamic Island: com o app em segundo plano, o tempo do descanso aparece na ilha; segure para ver o exercício e a próxima série.
4. Conclua o treino: o cartão mostra "Treino concluído" por uns 10 minutos e some. Comece outro e **descarte**: o cartão some na hora.
5. Se o cartão não aparecer: Ajustes > Anilha > Atividades ao Vivo ligado, e Ajustes > Face ID e Código > Atividades ao Vivo ligado.
6. **Lembretes:** Você > Lembretes > ligue "Lembrete de treino" (o iPhone pede permissão de notificação). Escolha um horário de academia daqui a 3 minutos num dia de academia do plano: o aviso "Treino de hoje" chega com o nome da ficha. Ponha o horário de volta depois. A mudança vale também para o site.
7. Se você tiver o site instalado no iPhone com notificações ligadas, o lembrete pode chegar duas vezes (um do site, um do app). Nesse caso, desligue as notificações do site.
8. **Voltar exercício:** num treino, pule um exercício. Na lista, ele aparece como "Exercício pulado" com o botão **Voltar exercício**; no modo foco, o menu "⋯" do alto tem **Voltar exercício pulado**. Ele volta com as séries.
9. **Séries:** no menu "⋯" de qualquer exercício da lista, teste **Mais uma série** e **Uma série a menos**. Séries já feitas nunca são tiradas.

## 10. Versão 0.23.1: aquecimento, Série feita na tela bloqueada e lembretes (10 minutos)

1. **Aquecimento no primeiro exercício:** comece um treino e, antes de registrar qualquer série, mande o último exercício com carga para **Fazer agora**. Ele passa a ter as séries de aquecimento, e o exercício que era o primeiro perde as dele. O mesmo vale para "Deixar para o fim" ou "Pular" no primeiro. Depois da primeira série feita, nada mais muda de lugar.
2. **Ao abrir o treino**, o iPhone pede permissão de notificação (só na primeira vez). Aceite: é ela que faz chegar o aviso de fim do descanso.
3. **Série feita na tela bloqueada:** registre uma série, bloqueie e espere o descanso zerar. O aviso "Descanso concluído" chega. No cartão, toque em **Série feita**: a série é registrada sem abrir o app, com a carga e as repetições mostradas, e o próximo descanso começa. Abra o app depois e confira se a série está lá.
4. Quando o descanso acaba, o cronômetro do cartão pode ficar em 0:00 (foi o que aconteceu no teste da 0.23.0: sem push, o cartão nem sempre se redesenha sozinho). O botão **Série feita** continua ali para seguir o treino.
5. **Lembretes:** Você > Lembretes mostra o próximo lembrete ("Próximo: quarta, 02/12, às 05:30...") e quantos estão agendados. Toque em **Testar notificação** e bloqueie o iPhone: o aviso de teste chega em 5 segundos. Se não chegar, confira Ajustes > Notificações > Anilha e o modo Foco.
6. Dia com treino já feito não recebe lembrete (como no site). Para testar o lembrete de verdade, escolha um horário daqui a uns minutos num dia de academia em que você ainda não treinou.

## O que me contar

- O que não bateu entre iPhone e site (qual tela, qual dado).
- Se a mesa do baralho voltou de onde parou.
- Se alguma mudança feita sem internet sumiu ou chegou duas vezes.
- Qualquer travamento, tela branca, texto cortado (principalmente em letra grande) ou botão difícil de tocar.

## Resultado do que foi automatizado

Preenchido pelo Claude a cada build; o resumo também fica no `PROGRESSO.md`.

| O quê | Onde roda | Resultado |
| --- | --- | --- |
| Testes do motor, análise, revisão, memória, calendário, duplicados, "como fazer", chat, ficha e sincronização (TypeScript) | CI iOS, build 30 | verde |
| Paridade TS e Swift, fila de gravação, desfazer, chat, baralho, ficha e sincronização (Swift) | CI iOS (`swift test`), build 30 | verde |
| Payload do iPhone no servidor e PWA locais: treino, análise, revisão, calendário (e2e) | CI iOS (Playwright), build 30 | verde |
| Prints de todas as telas, claro e escuro, mais baralho em tela pequena | CI iOS (simulador) | ver `PROGRESSO.md` |
| Site: tipos, lint e unitários | PC | 859 de 859 |
| Site: ponta a ponta | PC (Playwright) | 130 testes, todos passando depois da correção do teste da barra de abas |
| Sincronização entre dois aparelhos e banco real (PGlite) | PC | 8 de 8 |
