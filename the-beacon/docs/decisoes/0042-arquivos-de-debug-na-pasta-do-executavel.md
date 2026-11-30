# 0042 — Arquivos de debug na pasta do executável

- **Data**: 2026-11
- **Status**: aceita (substitui, na decisão 0031, só o lugar da cópia local da tabela)

## Contexto
No executável de debug exportado, "Salvar" da aba Tabela gravava a cópia local em `user://balance/<id>.json` (`%APPDATA%`), longe da pasta do jogo: é preciso abrir duas janelas do Explorer para achá-la, ela não viaja no zip, esquece-se de apagá-la e ela vale para qualquer build aberto depois, misturando sessões de teste. O `lighthouse_debug.txt` (decisão 0040) já fica ao lado do executável.

## Decisão
- Os arquivos que o modo debug lê ou grava ficam na pasta do executável e valem só para ele: cada pasta de build tem os seus, e um build novo começa só com os valores do projeto.
- A cópia local da tabela de balanceamento é um arquivo único, `balance_debug.json`, ao lado do executável, com uma entrada por dificuldade (`{"easy": {"version", "nights", "rows"}, ...}`) e uma linha da tabela por linha de texto. O tester não edita o arquivo à mão: a chave `_aviso` no topo (JSON não tem comentário) diz que ele é só leitura e manda usar a aba Tabela; o jogo a ignora ao ler e a reescreve ao salvar. "Salvar" troca só a entrada da dificuldade mostrada; "Apagar cópia local" tira só ela e apaga o arquivo quando ele fica vazio. Uma dificuldade sem entrada usa a tabela do projeto.
- Pelo editor nada muda: "Salvar" grava em `config/balance/<id>.json`. Build de release não lê cópia local.
- Cópias antigas em `user://balance/` passam a ser ignoradas.

## Alternativas descartadas
- **Manter em `user://`**: o motivo deste pedido (longe, persiste entre builds, não vai no zip).
- **Um arquivo por dificuldade ao lado do executável**: três arquivos a mais na pasta do jogo, sem ganho.
- **Formato `.txt`**: o conteúdo é JSON; a extensão certa avisa quem edita à mão.

## Consequências
Uma pasta de build sem permissão de escrita (ex.: dentro de Arquivos de Programas) faz "Salvar" falhar; a aba mostra o erro. Para levar os valores ao projeto, copia-se a entrada da dificuldade para `config/balance/<id>.json`.
