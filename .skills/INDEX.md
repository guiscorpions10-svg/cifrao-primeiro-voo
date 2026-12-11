# INDEX — qual skill consultar antes de mexer em quê

Skills instaladas em `.skills/` (clones rasos, conteúdo público):

- `.skills/gamedev/skills/godot/` — 12 skills de Godot 4.7
- `.skills/gamedev/skills/disciplines/` — 14 skills de disciplina (engine-neutral)
- `.skills/gamedev/skills/workflows/` — 2 skills de processo
- `.skills/superpowers/skills/` — 7 skills de método

Regra: leia a skill **antes** de escrever a primeira linha do sistema correspondente, não depois de quebrar.

## Godot — por sistema

| Vou mexer em | Leia primeiro | Por quê |
|---|---|---|
| Cena 3D, câmera, luz, material, céu, GridMap | `godot/godot-3d-essentials` | cena preta, mesh invisível, eixo errado |
| Qualquer script `.gd`, tipagem, `@export`, `await` | `godot/godot-gdscript` | erro de parse e tipo inferido |
| Árvore de nós, instanciar cena, `PackedScene` | `godot/godot-nodes-scenes` | nó nulo, `@onready` antes da hora |
| Sinal entre armadura, TELO, HUD, missão | `godot/godot-signals-groups` | acoplamento e ordem de conexão |
| Colisão do traje, área de dano, raycast do gancho | `godot/godot-physics` | corpo atravessando telhado |
| Animação da montagem peça por peça, voo, cutscene | `godot/godot-animation` | `AnimationPlayer` vs `AnimationTree` |
| Propulsor, plasma, rádio, música de perseguição | `godot/godot-audio` | som cortado, bus, loop |
| Fogo do propulsor, holograma do Voss, vidro da torre | `godot/godot-shaders` | shader que não compila, shimmer no celular |
| HUD, oficina, mapa, menus, toque no celular | `godot/godot-ui-control` | âncora, escala, alvo de toque |
| Save, tabela de upgrades, dados de missão | `godot/godot-resources` | `.tres` em vez de número no código |
| Teste automatizado sem abrir o jogo | `godot/godot-gdscript-headless-testing` | rodar headless no CI |
| Build PC/Android/iOS, export preset | `godot/godot-export` | export que falha ou pesa demais |

## Disciplinas — por sistema

| Vou mexer em | Leia primeiro | Por quê |
|---|---|---|
| Câmera do voo, deadzone, look-ahead | `disciplines/camera-systems` | câmera tremendo ou batendo em parede |
| Impacto, tremor, hit-stop, sensação de peso | `disciplines/game-feel` | o soco do Pesado parecer de papel |
| Controles PC + celular, rebind, buffer de input | `disciplines/input-systems` | toque que não responde |
| Voo, pouso, colisão de casco | `disciplines/physics-tuning` | jitter e tunelamento em alta velocidade |
| Soldado reptiliano, drone, patrulha, Sarn | `disciplines/ai-behavior-trees-utility-ai` e `disciplines/game-ai` | inimigo burro ou vidente |
| Layout da torre, da Doca, do ginásio da M09 | `disciplines/level-design` | missão que não ensina a si mesma |
| HUD, oficina, mapa, tela do post | `disciplines/game-ui-ux` | informação demais na tela |
| Mixagem de propulsor, plasma, rádio AM | `disciplines/audio-design` | tudo no mesmo volume |
| Falas do TELO, diálogo da delegacia | `disciplines/dialogue-systems` | diálogo que trava ou repete |
| Fogo, holograma, vidro, chapa suja | `disciplines/shader-programming` | efeito caro ou com artefato |
| Modelo da armadura, textura, cenário | `disciplines/create-game-assets` | pipeline de asset |
| 30 fps no celular | `disciplines/performance-optimization` | frame drop no voo |
| Save, dívida, relógio, progresso | `disciplines/save-systems` | save corrompido, relógio burlado |

## Processo — antes de codar

| Situação | Leia |
|---|---|
| Ideia nova, feature, mudança de design | `superpowers/skills/brainstorming` |
| Especificação de tarefa com várias etapas | `superpowers/skills/writing-plans` |
| Plano já escrito, hora de executar | `superpowers/skills/executing-plans` |
| Bug que não se explica | `superpowers/skills/systematic-debugging` |
| Antes de dizer "terminou" | `superpowers/skills/verification-before-completion` |
| Lógica nova (dívida, relógio, dano) | `superpowers/skills/test-driven-development` |
| Tarefa grande dividida em paralelo | `superpowers/skills/subagent-driven-development` |
| Documentar design do jogo | `gamedev/skills/workflows/game-docs` |
| Testar se uma mecânica é divertida em 1 h | `gamedev/skills/workflows/prototype-fast` |

## Ordem recomendada para começar a programar

1. `godot-3d-essentials` + `camera-systems` → cena de teste com o traje voando.
2. `input-systems` + `physics-tuning` → voo e pouso com bateria.
3. `godot-resources` + `save-systems` → dados de peça, upgrade, dívida e relógio.
4. `godot-ui-control` + `game-ui-ux` → HUD, oficina, mapa.
5. `godot-animation` → montagem peça por peça e cinematic de ignição.
6. `ai-behavior-trees-utility-ai` + `level-design` → M01, M02 e M03 jogáveis.
7. `performance-optimization` + `godot-export` → build Android antes da M04.

Nota: os documentos de design ficam em `docs/roteiro/`. Este índice não substitui o roteiro; ele diz qual skill abrir quando o código começar.
