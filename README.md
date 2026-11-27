# Farol de Cinzas

Jogo de cartas para Windows x64 em Godot 4.4.1. A Bruxa do Brejo e o Oleiro do Luto defendem um farol por cinco noites. Entre os combates, a dupla gasta Cinzas para melhorar seis cômodos e encontrar novas técnicas.

![A Bruxa e o Oleiro na Travessia das Marés](docs/combate.png)

## Jogar

Baixe a branch `dev` como ZIP e extraia todo o conteúdo. Abra **Farol de Cinzas.exe** na mesma pasta de **Farol de Cinzas.pck**. Para editar, importe **Fonte/project.godot** na Godot e pressione **F5**.

## Cartas e alvos

- Arraste um ataque para o **inimigo** ou uma carta de cura ou guarda para o **aliado** que deve recebê-la. A ação acontece ao soltar.
- Arraste para o **braseiro** no canto inferior esquerdo para aplicar o efeito de queima. A cópia sai da expedição, o farol ganha luz e a dupla recebe uma Cinza. O braseiro mostra a previsão antes da soltura. Soltar fora de um alvo válido devolve a carta à mão sem cobrar Fôlego.
- Cada turno começa com **3 de Fôlego**. O número na carta indica o custo. Passe o mouse nos símbolos sob a vida para consultar os efeitos ativos e suas cargas.
- **Encerrar turno** executa as intenções anunciadas acima do inimigo. Cartas guardadas ficam na mão. Quando a compra acaba, é possível pagar 2 de Chama para reacender o descarte de um herói. Chama zero encerra a expedição.

Também é possível clicar em uma carta e depois no alvo. As teclas 1–9 e 0 selecionam a mão, U joga no alvo padrão, Q queima e Espaço encerra o turno. Esc pausa e F11 alterna tela cheia.

## Fonte e verificação

| Arquivo | Função |
|---|---|
| Fonte/regras.gd | Jogadas, alvos, Fôlego, status e progressão |
| Fonte/mesa.gd | Mão, indicadores, interface, animação e áudio |
| Fonte/arena.gd | Cenários, recorte dos combatentes e contato com o piso |
| Fonte/cartas.json e Fonte/balance.json | 24 técnicas, inimigos e parâmetros de dificuldade |
| Fonte/arquivos.gd | Checkpoints, recuperação e leitura dos saves antigos |

O preparador recompila o PCK a partir de Fonte. O preset **Windows Desktop** também exporta o jogo pelo editor. Os testes rodam no próprio motor. No PowerShell da pasta do jogo:

```powershell
& ".\Preparar e jogar.cmd" --verificar
& ".\Farol de Cinzas.exe" --headless --script res://ensaio.gd
& ".\Farol de Cinzas.exe" --headless --script res://simulador.gd -- --inicio=700001 --n=1000 --saida=resultado.json
```

Os três slots da 0.7 gravam gerações próprias. A importação da 0.5 e 0.6 conserva a noite, os PV, o baralho, as Cinzas e os cômodos. Uma trilha antiga pendente reabre no turno do jogador com Fôlego cheio. Os arquivos de origem ficam disponíveis para a versão anterior.

Os personagens, os ambientes do farol e as 24 cartas usam ilustrações de estilo cartoon, geradas para esta edição e integradas ao jogo em Godot. Os sons são sintetizados pelo jogo. O motor Godot é distribuído sob a [licença MIT](https://godotengine.org/license/).
