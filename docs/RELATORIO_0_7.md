# Farol de Cinzas 0.7

A Bruxa e o Oleiro voltaram a jogar cartas diretamente da mão. Ataques miram o inimigo, cura e guarda miram um aliado. Soltar no braseiro queima aquela cópia até o fim da expedição. O jogador vê o custo e o efeito antes de soltar. As urnas deram lugar à proteção direta do Oleiro, que pode guardar um aliado ou tomar a frente de um golpe.

Os quatro campos de combate, o refúgio, as vistas dos cômodos, os seis combatentes e as 24 cartas receberam arte cartoon. Os pontos de contato dos pés e suas sombras acompanham cada personagem durante o ataque. A vida fica junto ao personagem, e cada efeito ativo tem símbolo, quantidade e descrição ao passar o mouse.

## Validação na Godot 4.4.1

| Verificação | Resultado |
|---|---|
| Regras de combate, progressão e saves em headless | 39 verificações aprovadas |
| Mão, arraste válido e inválido, queima, guarda, pausa e turno inimigo | Autoteste da interface aprovado em 1200 × 790 e 1280 × 720 |
| Preset Windows Desktop | Importação, exportação e autoteste do executável exportado aprovados |
| Simulação com sementes de 700001 a 701000 | 389 vitórias em 1.000 expedições, 12,82 turnos por expedição e Chama média de 7,50 |

O uso de cada carta e cômodo está no [resultado integral do simulador](validacao-07.json). O jogador automático venceu as três primeiras noites em todas as sementes, mas terminou só 389 das 930 expedições em que chegou à quinta noite. Em 477 expedições a Chama se apagou. A taxa mede essa estratégia automática. A dificuldade para jogadores humanos ainda precisa de playtest.

## Ferramentas e próximos testes

A direção de arte e a composição da interface usaram as skills frontend-design e imagegen. A revisão de regressões, a investigação dos defeitos e a simplificação do código recorreram aos roteiros find-bugs, systematic-debugging e code-simplifier. As capturas vieram do próprio jogo na Godot.

1. Observar a primeira partida de jogadores novos e medir quantos entendem o braseiro sem explicação.
2. Testar uma estratégia de conservação de cartas e compará-la à política atual nas cinco noites.
3. Investigar Pinça da forja, Ressonância e Som do bastião. O jogador automático recebeu as três técnicas e só as usou como combustível.
