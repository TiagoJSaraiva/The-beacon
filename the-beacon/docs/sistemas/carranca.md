# Carranca

## Propósito
Armadilha do nevoeiro dentro do farol: cega o jogador e, com o tempo, o derruba (entrega 2; substitui o Homem de Nevoeiro).

## Componentes
- `figurehead/figurehead_tracker.gd` (`FigureheadTracker`, puro): limite, intervalos de volta, contagem até a derrubada, dissolução.
- `figurehead/figurehead_spawn_rules.gd` (`FigureheadSpawnRules`, puro): área pela altura, áreas tomadas pelo nevoeiro, ponto fora da vista e longe, caminho que chega à âncora (`reaches_anchor`).
- `figurehead/figurehead.tscn` (`Figurehead`, `Node3D` sem corpo físico): imóvel e translúcida; pula no jogador ou se dissolve quando o diretor manda.
- `figurehead/figurehead_director.gd` (`FigureheadDirector`, nó no `World`, recebe o `Player` e a âncora, a porta de dentro, em `setup()`): surgimento, gatilho, luz, ataques. Para o painel de debug: `spawn_in_front_of_player(distância)` (ponto da navmesh mais perto, mesmo sem nevoeiro; some na próxima mudança de estágio se a área não estiver no nevoeiro), `dissolve_all()` (sem contar como destruída) e `active_count()`.

## Modelo
Pendente: segue o greybox; a escolha do modelo placeholder ficou para depois (`status.md`).

## Regras
- Surge só nas áreas já tomadas pelo nevoeiro: térreo (`GROUND_FLOOR`), escada (`STAIRS`) e cabine (`CABIN`). A área de um ponto vem da altura (`stairs_from_height` 3.84, `cabin_from_height` 10.6).
- O ponto é aleatório na navmesh do interior (até `spawn_attempts` tentativas): fora do campo de visão do jogador (`view_half_angle_degrees` 60° a partir do olhar), a pelo menos `min_spawn_distance` e com caminho pela navmesh até a porta de dentro (o fim do caminho a até `anchor_reach_tolerance`, 0,5 m, dela). A navmesh também cobre ilhas sem ligação com o chão: o telhado do farol (quase 40% dos pontos sorteados), o topo da carcaça da casa de máquinas e o do tanque; sem esse filtro, a carranca surgia lá, flutuando fora do chão. Ela surge virada para o jogador, com os pés na navmesh (uns 10 a 20 cm acima do piso).
- No máximo `max_simultaneous` (3) ao mesmo tempo, com `spawn_interval_seconds` entre uma aparição e a seguinte.
- Com o jogador a até `trigger_range` e linha de visão livre (`world`/`barriers`), ela pula nele: cega por `blind_seconds` (tela preta) e some.
- Depois de `blinds_before_knockdown` cegueiras, o ataque seguinte derruba: o jogador ajoelha e não se move, não pula, não interage nem solta o galão por `knockdown_seconds` (`Player.knock_down`); o olhar e a lanterna continuam livres. A contagem recomeça.
- Sob o cone aceso da lanterna, com linha de visão livre, por `dissolve_seconds` contínuos, ela se dissolve.
- A vaga de uma carranca volta depois de `respawn_after_destroyed_seconds` (dissolvida) ou `respawn_after_attack_seconds` (atacou). Se o nevoeiro deixa a área dela, ela some e a vaga volta na hora.
- A noite seguinte começa sem carrancas e com a contagem zerada.

## Sinais
- `FigureheadDirector.appeared`, `dissolved`; `player_blinded(seconds)` → `Hud.show_blindness`; `player_knocked_down(seconds)` → `Player.knock_down`.
- `FogSystem.stage_changed` → `FigureheadDirector.set_fog_stage`.

## Testes
- `test/unit/figurehead_tracker_test.gd`, `figurehead_spawn_rules_test.gd`.
- `test/scenes/figurehead_test.gd`: com o nevoeiro no farol, surge longe do jogador e, com ele perto e à vista, pula e cega; com muitas vagas e sem intervalo, todas as que surgem têm caminho até a porta e ficam abaixo do telhado.
- `test/scenes/player_test.gd`: a derrubada segura o jogador, bloqueia interagir e sentar, e depois o solta.
