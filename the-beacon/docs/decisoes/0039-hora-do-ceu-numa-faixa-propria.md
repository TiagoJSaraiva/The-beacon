# 0039 — Hora do céu numa faixa própria

- **Data**: 2026-11
- **Status**: aceita (substitui a 0028 só no mapeamento da hora do relógio para a hora do céu)

## Contexto
A 0028 levava a hora do relógio da noite direto ao céu da Sky3D. Com a data e o lugar fixados (11/06/2025, latitude 30° N, UTC+1), o sol se põe às 20h e nasce às 6h: a noite do jogo cobria exatamente o intervalo entre o pôr e o nascer do sol, e o jogador via um pôr do sol às 20h. Medido na Sky3D: o sol a −0,6° às 20h, −6° às 20h30, −12° às 21h e −21° às 22h; com o sol a −12° o horizonte ainda fica vermelho, e a lua só aparece depois das 21h30.

## Decisão
- A lua cheia, o lugar e a data da 0028 continuam como estão.
- O `SkyClock` deixa de copiar a hora do relógio: ele espalha o andamento da noite (`NightClock.progress()`, de 0 a 1) numa faixa de horas do céu, `SkyTimeRules.sky_hour`, em linha reta. A faixa padrão vai de 22h a 5h30 (`SkyClock.sky_start_hour` e `sky_end_hour`): a noite começa roxo-escura, com a lua à vista e um resto de crepúsculo, e termina no clarão laranja do amanhecer (sol a −6°).
- O relógio de parede e todo o resto do jogo seguem a hora do relógio da noite (20h a 6h); só o céu usa a faixa.

## Alternativas descartadas
- **Mudar a data** para uma de noite longa: a lua cheia de inverno passa quase no zênite e sai do enquadramento das câmeras do mar.
- **Mudar o fuso** (`utc`): o amanhecer das 6h chegaria com o dia claro, e o céu perderia o clarão do fim da noite.
- **Faixa de 21h a 5h30**: o horizonte ainda fica vermelho no começo, e o jogador ainda vê cara de pôr do sol.

## Consequências
O céu anda 7,5 h durante as 10 h do relógio, então o sol, a lua e as estrelas se movem cerca de 25% mais devagar que o relógio mostra. Mudar a data ou o lugar da Sky3D exige medir de novo a altura do sol nas duas pontas da faixa. A hora do céu não aparece em lugar nenhum da interface.
