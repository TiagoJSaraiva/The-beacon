# 0040 — Altura do térreo ajustável no modo debug

- **Data**: 2026-11
- **Status**: aceita

## Contexto
O patrão quer testar faróis com o térreo mais alto ou mais baixo tendo só o executável de debug, sem o código-fonte. O farol é greybox CSG com a escada em caracol gerada por parâmetros, mas a cabine, o patamar, o alçapão e a escada de mão estão em posições fixas na cena. A escada em caracol precisa terminar sempre no patamar sob o alçapão e continuar subível pelo jogador e pelo Afogado (navmesh com `agent_max_slope` de 40°). Não é recurso do jogo final.

## Decisão
- O farol se ajusta em tempo de execução, antes de assar a navmesh, a partir de um multiplicador da altura do térreo (10,8 m na cena). O componente `LighthouseHeight` sobe a casca e tudo da cabine para cima, acompanha a parede inclinada com o que está preso nela e refaz a escada (regras em `LighthouseHeightRules`).
- A escada mantém a base, os raios e o ponto de chegada; o topo sobe junto com o piso. Passando de 30° no meio da largura, ela ganha voltas inteiras. Abaixo de 10° (térreo baixo), o multiplicador é travado; acima de ×3 também.
- No executável de debug, o multiplicador vem de `lighthouse_debug.txt`, na pasta do `.exe`, criado com um modelo comentado na primeira execução. Pelo editor, vem do `@export` `editor_scale` do nó `LighthouseHeightOverride` no `game.tscn` (salvo em 1): um arquivo local não pode mudar o farol dos testes. Fora do modo debug (`DebugMode.is_active()`), nada muda.
- Vale ao carregar a noite (próxima noite ou "Recomeçar a noite").
- Com a altura mudada, a navmesh é assada numa cópia com a caixa mais alta e a partição em camadas (`SAMPLE_PARTITION_LAYERS`): com a escada passando sobre si mesma, a watershed deixava trechos da rampa sem ligação em algumas alturas (×2,1 a ×2,8). O farol padrão continua com a watershed.

## Alternativas descartadas
- **Escalar o farol inteiro em Y**: distorce a cabine, os modelos, as colisões e a escada de mão.
- **Campo no painel de debug**: o pedido foi o arquivo; o painel pode ganhar o campo depois, chamando a mesma aplicação.

## Consequências
Objetos novos da cabine ou presos na parede do térreo precisam entrar numa das listas do `LighthouseHeight`, ou ficam no lugar quando a altura muda. As câmeras do exterior não acompanham (com o farol baixo, as do mar podem passar da cabeça do farol). Com a parede mais ou menos inclinada, a borda de fora da escada no topo entra nela ou se afasta alguns centímetros.
