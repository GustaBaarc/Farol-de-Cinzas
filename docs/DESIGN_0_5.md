# Farol de Cinzas 0.5 · Cinco noites

Este documento registra a versão 0.5. Na versão 0.7, a dupla joga cartas da mão diretamente nos alvos, e o braseiro recebe as cartas queimadas. Os cômodos continuam valendo por uma expedição. As regras em vigor estão no [LEIA-ME](../README.md).

## A decisão na ponte

O Vigia anuncia um golpe na Bruxa no terceiro tique. O Oleiro pode preparar uma urna até o segundo. Se a Bruxa conseguir semeá-la antes do ataque, a quebra devolve veneno ou dano ao inimigo. Começar pela semente preserva o efeito básico da carta e perde a combinação. Queimar uma carta compra tempo para o farol ao custo daquela cópia pelo restante da viagem.

## Da distribuição 0.4 à edição jogável

Na 0.4, mesa.gd administrava energia, descarte obrigatório, reciclagem automática, bloqueio pessoal e reposição das queimadas. Veneno e sangramento disparavam juntos. A escolha entre dois destinos conduzia a combates e a uma recompensa global. O clique de queima dependia da faixa inferior de uma carta que se deslocava ao receber o mouse. O autoteste chamava diretamente a ação.

Na 0.5, regras.gd é o núcleo independente. A arena, a prévia da trilha, o teste das cinco noites e a retomada de um plano usam a mesma ordenação de eventos. A interface conserva a pintura do refúgio, a arena em profundidade, as dez ilustrações, os quatro adversários e os efeitos procedurais.

| Fase | Mudança entregue | Aceite |
|---|---|---|
| A | Chama, Cinzas, cópias identificadas, descarte por herói e queima permanente | Queimar uma duplicata exata, atingir o teto de luz, recusar ou pagar o reacendimento, verificar extinção |
| B | Duas mãos, retenção, trilha, edição, marés e confirmação | Arrastar para a trilha, reordenar, retirar, recusar excesso e confirmação vazia |
| C | Urnas, sementes, Brecha e gatilhos de status | Inverter a ordem, interceptar, quebrar uma vez, preservar semente e limitar a duas urnas |
| D | Cinco noites com padrões alternados declarados em dados | Antever o tique, priorizar a carta no empate, mostrar os alvos e interromper uma intenção por sangramento |
| E | Farol diurno, ofertas elegíveis, seis cômodos e três arquivos | Vencer o chefe por ações legais, retomar compras e recompensas e recuperar uma geração interrompida |

## Regras da expedição

- **Luz e pilhas.** A dupla começa com 6 de Chama, até 10. Cada ciclo completo custa 1. Queimar dá 2 de Chama e 1 Cinza na resolução. A Fornalha amplia a luz. Uma carta usada vai ao descarte do dono. Uma queimada fica fora da expedição. Ao faltar compra, reacender o descarte de um herói custa 2 de Chama. A interface informa o saldo e pede confirmação, inclusive se o pagamento apagar o farol.
- **Trilha.** Cada noite tem um limite fixo configurável, inicialmente 10 tiques nas cinco. Cada carta ocupa de 1 a 3. Maré alta favorece a Bruxa e baixa favorece o Oleiro, com desconto de um tique e mínimo de um. A ação conclui no último tique ocupado, antes da intenção empatada. O jogador pode editar um plano excessivo, e a confirmação exige ao menos uma carta. As cópias ainda por resolver ficam na mão quando o inimigo cai.
- **Penumbra.** Ao confirmar com até 3 de Chama, os ataques daquela resolução ganham 2 de dano. A marca permanece até o fim da resolução, mesmo que uma queima aumente a luz. Roubo e extinção mantêm os valores anunciados.
- **Dupla.** O Oleiro cria urnas ou abre Brecha. A Bruxa pode semear veneno, cura ou esporos, ou consumir a Brecha para dano adicional. Cada urna suporta uma semente e possui durabilidade. A primeira urna disponível intercepta por padrão e o jogador pode escolher a prioridade. Ataques dirigidos a uma urna específica perdem o alvo se ela estiver vazia. Na quebra, o conteúdo age uma vez e os cacos acrescentam sangramento.
- **Status.** O sangramento fere antes de cada intenção, inclusive o roubo, e conserva as cargas. Veneno age após a última intenção e perde uma carga. O desgaste da Chama ocorre se a noite continuar.
- **Expedição.** Vigia, Cervo, Sineiro, Vigia Encharcado e Guardião ocupam as cinco noites. A vitória credita 3 Cinzas uma vez e sorteia três técnicas distintas dos cômodos elegíveis. A escolha entrega uma cópia nova. As cópias queimadas permanecem registradas ao gastar Cinzas e ao reunir as mãos sobreviventes para outra noite.

## Cômodos e persistência

Os seis níveis pertencem exclusivamente à expedição. Uma nova partida começa com Estufa e Oficina no nível 1 e os demais cômodos no nível 0. As melhorias até o nível 3 custam 2, 3 e 4 Cinzas conforme o nível anterior.

| Cômodo | Benefício |
|---|---|
| Estufa | Amplia a potência das técnicas da Bruxa e libera Vidro de seiva no nível 2 |
| Oficina | Reforça as técnicas e urnas do Oleiro e libera Urna dos ecos no nível 2 |
| Fornalha | Acrescenta luz à queima e abre a forja de uma técnica elegível por 2 Cinzas |
| Observatório | Antecipa a primeira sequência das próximas noites e evita o desgaste a cada terceiro, segundo ou primeiro ciclo conforme o nível |
| Cisterna | Cura a dupla e estabelece um piso para a Chama ao anoitecer |
| Refúgio | A capacidade por herói nos níveis 0 a 3 é de 3, 3, 4 e 5 cartas |

balance.json concentra os preços, as noites, os padrões, os limites e os benefícios. cartas.json define as dez técnicas e os dois modos. O menu preserva histórico por arquivo. Ao confirmar uma trilha, o save guarda o estado anterior aos eventos, a fila e o sorteio. Uma interrupção repete o plano desde o início. Há checkpoints ao fim da resolução e após decisões concluídas do dia. Ao voltar ao refúgio durante a edição, vale o último checkpoint.

O leitor verifica o envelope e SHA-256. Uma partida 0.4 recebe aviso antes de iniciar a viagem pelas novas regras. O histórico do arquivo acompanha a nova partida e os arquivos físicos da 0.4 permanecem disponíveis.

## Riscos para o playtest

O esgotamento de cartas e uma queima dominante são riscos de balanceamento. A semente de regressão demonstra um percurso possível. Para avaliar dificuldade, será necessário medir várias estratégias e sementes. O indicador de queima, os tiques e a previsão usam o mesmo estado do resolvedor. Uma captura de tela e um teste de entrada nativa acompanham a validação descrita no relatório.

## Reservado para a 0.6

F amplia o catálogo para cerca de 24 técnicas. G aprofunda a apresentação visual e sonora. H mede 1.000 expedições, a distribuição de derrotas e a meta de 30%–55% com o farol inicial. O limite variável por Chama, a Penumbra avaliada em cada golpe, a passagem voluntária e o checkpoint no meio da resolução ficam reservados para uma decisão posterior de design.
