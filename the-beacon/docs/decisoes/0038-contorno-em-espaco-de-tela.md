# 0038 — Contorno de destaque em espaço de tela

- **Data**: 2026-11
- **Status**: aceita

## Contexto
O contorno do objeto mirado era um casco invertido (a malha redesenhada um pouco maior, só com as faces de trás, em branco). Nas quinas vivas dos modelos (cadeira, caixas do painel e do monitor) as normais não são compartilhadas, então o casco abria fendas e pontas, e ainda desenhava as linhas internas da malha. O desenvolvedor pediu o acabamento do "Highlight" do Roblox Studio: traço liso e contínuo em volta da silhueta.

## Decisão
- O contorno é feito em espaço de tela, em duas passadas (`components/highlight_renderer.tscn`):
  1. Uma câmera auxiliar, num `SubViewport` do tamanho do buffer 3D (janela × `scaling_3d_scale`, em RGBA16F e MSAA 4x), desenha só a camada de render 5 (`highlight_mask`). Cada pixel guarda a cobertura (R) e a distância à câmera (G).
  2. Um quad de tela cheia, filho da câmera do jogador (camada 3, que as câmeras de segurança não veem), lê a máscara, alarga a silhueta em N pixels e pinta só a faixa de fora, com largura constante na tela. Esconde o que está atrás de outro objeto comparando a distância da máscara com a profundidade da cena.
- O `OutlineHighlight` do objeto cria, na primeira vez que ganha foco, uma cópia de cada malha do alvo (`MeshInstance3D`, e formas CSG raiz por `bake_static_mesh`) na camada 5, filha da malha original, e alterna a visibilidade conforme o foco. Ele entra no grupo `highlight_active` em foco. O `HighlightRenderer` não conhece o `OutlineHighlight`: só desenha a máscara e o quad enquanto o grupo tem alguém.
- Largura padrão de 3 px numa tela de 1080 de altura, escalada pela altura do buffer (`HighlightRules.thickness_px`). Preenchimento translúcido desligado por padrão (`fill_color` com alfa zero); fica a um valor de distância.

## Alternativas descartadas
- **Consertar o casco invertido** (normais suavizadas pré-calculadas ou expansão em espaço de tela): ainda quebra em modelos importados com quina viva e continua desenhando linhas internas.
- **`CompositorEffect` com compute shader**: faria tudo numa passada só, mas exige boilerplate de `RenderingDevice` em GDScript, mais difícil de ler e manter.

## Consequências
- O contorno mostra só a silhueta: as linhas internas (ripas da cadeira, junções) deixam de aparecer, como no Roblox.
- Custo extra na GPU só com algo em foco: uma passada da máscara (poucas malhas) e um quad com 24 amostras por pixel. Medir em 1080p na GPU integrada.
- Malhas com `Skeleton3D` não são suportadas pela cópia (nenhum alvo atual usa). Uma forma CSG que mudar de tamanho depois do primeiro foco não atualiza a cópia.
- A câmera da máscara copia pose e lente da câmera do jogador a cada quadro enquanto ativa; uma câmera nova que também desenhe contorno precisa de outro `HighlightRenderer`.
