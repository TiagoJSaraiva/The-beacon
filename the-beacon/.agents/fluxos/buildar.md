# Fluxo: build de debug para testes

Gera o zip que o desenvolvedor passa ao patrão: o executável de debug, os arquivos de debug com os valores do projeto e o LEIA-ME (decisão 0042). Não faz commit de nada em `dist/`.

1. Confira o estado:
   - `git status --short`: o build sai da árvore de trabalho. Se houver alteração não commitada, liste-a e diga que ela entra no build.
   - Rode `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check.ps1 -Fast`. Se falhar, pare e reporte: não gere build de código quebrado.
2. Confira se `scripts/build/LEIA-ME.txt` está em dia com as ferramentas de debug que o patrão usa (`docs/sistemas/debug.md`, decisões recentes, `git log` desde a última mudança do LEIA-ME):
   - O LEIA-ME cobre só o que o desenvolvedor pediu para o patrão (hoje: altura do térreo, câmeras do monitor e o `balance_debug.json`). Ferramenta de debug nova entra se o pedido dela disser que é para o patrão; em dúvida, pergunte antes de buildar.
   - Uma ferramenta já descrita que mudou de tecla, limite, arquivo ou comportamento: corrija o texto.
   - Se mudou o LEIA-ME, faça um commit só dele (regras de commits em `AGENTS.md`) antes de buildar.
3. Rode `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build.ps1` (leva menos de um minuto). Ele apaga `dist/debug/`, exporta, escreve `lighthouse_debug.txt` e `balance_debug.json`, copia o LEIA-ME, testa o executável sem janela e gera `dist/TheBeacon-debug-AAAA-MM-DD.zip`. Se terminar com `ERRO`, reporte a mensagem e o trecho relevante de `dist/export-debug.log`.
4. Responda com:
   - O caminho do zip e o tamanho.
   - O commit em que o build foi gerado (`git log --oneline -1`) e as alterações não commitadas que entraram, se houver.
   - O que mudou no LEIA-ME, se mudou.
   - Que o teste do executável só abre o menu principal sem janela: as ferramentas foram validadas pelos testes e pelo editor, não jogando o build.
