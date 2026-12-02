# 0043 — Medidor de meia-lua na mesa da cabine

- **Data**: 2026-12
- **Status**: aceita (substitui a 0037)

## Contexto
A decisão 0037 pôs o medidor do gerador de emergência na parede da cabine, como barra, deixando a posição em aberto para o patrão. O tester pediu o medidor na mesa e no formato de mostrador de carro, em meia-lua com ponteiro.

## Decisão
- O `CabinFuelGauge` é filho da `Desk`, na ponta esquerda dela (do ponto de vista da cadeira), no lado oposto ao rádio, girado 35° para a cadeira. Sobe com a mesa quando a altura do térreo muda (decisão 0040), por isso saiu de `LighthouseHeight.raised_nodes`.
- `power/fuel_gauge.tscn` é um mostrador de meia-lua modelado na própria cena (placeholder, sem modelo de terceiros): base, aro e face em meio disco (CSG), marcas de quarto em quarto, E em vermelho à esquerda, F à direita e ponteiro vermelho. O giro vem de `FuelGaugeRules.needle_degrees` entre `empty_degrees` (70°) e `full_degrees` (−70°).
- Sem brilho próprio: as letras são `Label3D` sombreadas, e o mostrador só aparece com luz, como os medidores do térreo.
- O resto da 0035 vale: repete o nível do gerador de emergência, só leitura, funciona sem energia, e o medidor do próprio gerador continua.

## Alternativas descartadas
- **Modelo baixado da internet**: buscar, licenciar e importar custa mais do que um placeholder simples, e o modelo final ainda vai mudar.
- **Manter a barra, só mudando de lugar**: o pedido era o formato de carro, que se lê de relance pelo ângulo do ponteiro.

## Consequências
O medidor fica à vista de quem está sentado, sem erguer o olhar. Para mudá-lo de lugar, basta mover a instância dentro da `Desk`; trocar por um modelo final exige manter o nó `NeedlePivot` (girado em Z) ou adaptar o `FuelGauge`.
