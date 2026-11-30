# 0041 — Modo de controle das câmeras de segurança no debug

- **Data**: 2026-11
- **Status**: aceita

## Contexto
O desenvolvedor e o patrão querem testar, jogando, outras posições, rotações e campos de visão para as três câmeras de segurança do monitor, sem editar a cena. O painel de debug (decisão 0024) só tem campos numéricos, lentos para achar um enquadramento.

## Decisão
- Nó `CameraControl` (`debug/camera_control.tscn`, `CanvasLayer`) filho do `Game`, depois do `DebugPanel`, para receber a entrada antes dele e do menu de pausa. Só age com `DebugMode.is_active()`.
- Mirando o monitor da mesa (o interativo em foco é o `SwitchPoint`), a ação `debug_camera` (U) pega a câmera do canal aberto: o jogador fica travado (`active_changed` → `Game._lock_player`) e a imagem dela ocupa a tela, renderizando sempre. U, `pause` ou `ui_cancel` saem; `debug_menu` é ignorado enquanto o modo dura.
- Movimento com ações: reaproveita `move_*` (anda no plano da direção da câmera), `jump` (sobe) e `sprint` (rápido); ações novas só de debug, só no teclado e fora da tela de remapeamento: `debug_camera` (U), `debug_camera_down` (Ctrl), `debug_camera_look_*` (setas), `debug_camera_zoom_in`/`out` (PageUp/PageDown, campo de visão) e `debug_camera_reset` (Backspace, volta à pose da cena). Regras puras em `CameraNudgeRules`.
- Ao sair, a pose vai para o console (posição, giro, inclinação, `fov` e um ponto à frente para o marcador `target`, que a câmera mira ao carregar) e fica guardada até fechar o jogo, valendo também nas noites seguintes.

## Alternativas descartadas
- **Teclas físicas lidas direto no script, sem ações**: foge da convenção de ações semânticas e o teste de cena não as simula.
- **Campos de posição e rotação no painel**: lento para achar um enquadramento; o console já devolve os números exatos.

## Consequências
O input map ganha nove ações só de debug. Uma câmera movida muda também o que o rádio ouve (o enquadramento dela). Levar a pose testada para a cena exige mover o nó da câmera e o marcador `target` no `exterior.tscn`.
