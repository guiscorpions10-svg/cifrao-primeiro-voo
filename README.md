# Projeto Cifrão: O Primeiro Voo

Fatia jogável Web do jogo (Godot 4.7.2, `gl_compatibility`). Roda no navegador,
inclusive no celular.

## Jogar

https://projeto-cifrao-o-primeiro-voo-4w01pt.freebuff.site/

Hospedado como Freebuff Site (ambiente production, publicado).

Este repositório guarda o código e a documentação do projeto. O GitHub Pages
deste repo **não** serve o jogo: o export tem um wasm de 39,5 MB, acima do que
dá para publicar por aqui — o site é servido pelo Freebuff, com o wasm cortado
em duas partes e remontado por um Worker.

## Atualizar a publicação

```bash
./tools/build_web.sh    # exporta para build/web
# sincronizar site/public com build/web e redeployar o Freebuff Site
```

A build web não usa threads (`variant/thread_support=false`): não depende de
`SharedArrayBuffer` nem dos headers COOP/COEP, por isso abre no celular sem
configuração extra.

---

# Projeto Cifrão: O Primeiro Voo — fatia jogável 1

Ação/aventura 3D em Godot 4.7 (Forward+, PC primeiro). Esta é a primeira fatia:
menu, criação de personagem, oficina com montagem peça por peça, primeiro upgrade,
rua de Santa Dalva em greybox com iluminação, voo com tanque e um invasor básico.

O roteiro completo está em [`docs/roteiro/`](docs/roteiro/00-visao-geral.md).

## Abrir no Godot (PC)

1. Godot **4.7** (Forward+). Abra esta pasta pelo `project.godot`.
2. F5. O jogo começa no menu.

O projeto é Forward+ por decisão de arte. A build web roda em `gl_compatibility`
(WebGL2) — `tools/build_web.sh` troca a linha do renderer só durante o export e
restaura depois.

## Build web + servidor local

```bash
GODOT=/caminho/para/Godot_v4.7.2-stable_linux.x86_64 ./tools/build_web.sh
python3 tools/serve_web.py 3000
# abra http://localhost:3000
```

O servidor manda `COOP`/`COEP` e o MIME de `.wasm`; sem isso a build não sobe.

## Controles

| Ação | Tecla |
|---|---|
| Andar | WASD |
| Olhar | mouse (clique captura) |
| Subir / voar | Espaço |
| Cortar motor e pousar | E |
| Bancada / porta (na oficina) | E |
| Mapa | M ou Tab |
| Menu de pausa | Esc ou P |

Com `?dev=1` na URL aparece na tela de criação o botão **"atalho de teste: ir para a rua"**, que pula
a oficina com a armadura vestida — serve para revisar a rua rápido.

## Menu de pausa

Esc ou P congelam o jogo (`get_tree().paused`), libertam o mouse e abrem o menu
sobre o quadro parado, escurecido e desfocado. O menu é um `CanvasLayer` com
`process_mode = ALWAYS`; o mesmo vale para `GameState` e `Audio`, então a música
continua e abaixa 13 dB enquanto a pausa está aberta.

Seções:

- **RETOMAR** — missão atual, objetivo, caixa, dívida, armadura, relógio e a
  lista de controles.
- **MAPA** — planta inteira de Santa Dalva (`scripts/ui/map_overlay.gd`): sete
  bairros nomeados, avenidas, linha férrea, dez pontos de interesse e as dez
  missões do capítulo 1 com estado lido do save (concluída, atual, bloqueada).
  Zoom com roda/pinça e pan por arraste (mouse e toque), mais botões +, − e
  recentrar.
- **CONFIGURAÇÕES** — música e efeitos no `AudioServer`, sensibilidade do mouse
  e do analógico, inverter eixo Y, suavidade da câmera, tela cheia e qualidade
  baixa/média/alta (sombras, MSAA, distância de visão e de sombra). Tudo grava
  em `user://settings.cfg` e volta na sessão seguinte.
- **PROGRESSO** — "Capítulo 1 — X de 10 missões", barra e porcentagem do
  capítulo, porcentagem total e resumo com dinheiro, dívida e upgrades. A conta
  sai de `GameState.missions_done` (save real), não de número fixo.
- **SAIR** — volta ao menu principal com confirmação, com ou sem salvar.

O mapa do HUD (tecla M) usa o mesmo desenho. Teste headless:
`tests/check_pause.gd` (pausa, quatro seções, configurações que voltam do
arquivo, progresso, zoom/pan, retomar).

A música da cidade é um pad sintetizado em `tools/gen_audio.py`
(`audio/night_pad.wav`), toca no bus `Music`.

## Missões 2 a 4

`m02` (O Cofre do 74º), `m03` (Ventilação) e `m04` (Curto-Circuito) usam o
mesmo `MissionManager` da M01. Cada missão tem anel de contrato próprio, salvo a
M04, que começa sozinha quando a M03 termina. A M02 exige a M01 no save; a M03
exige a M02; a M04 exige a M03 (`is_unlocked`).

A Torre Sovereign (`scripts/world/sovereign_tower.gd`) tem garagem, saguão,
cofre no 74º, duto no topo e corredor de laser. Objetivos `interact` chamam
`Mission.notify_action()`. O estilo muda o resultado: no Furtivo a câmera do
saguão nunca vê o Leo (ruído 0); Ágil e Pesado fazem ruído e disparam o alarme.
O cofre muda de método por estilo (soco, pulso ou cabo).

Teste headless: `tests/check_missions.gd` (percorre as três, confere caixa,
relógio, save e porcentagem). No navegador, `?done=m01&mission=m02` começa uma
missão direto para teste; `F9` pula para o objetivo atual.

## Missões 5 a 7

`m05` (Bancada) roda na oficina: o painel da bancada vira a lista de passos
(vender o plasma, consertar, instalar a voz plena do Cláudio, resolver a dívida
com o Espinela, ouvir a gravação). A cena `claudio_voice` mostra o limitador
saindo e o LED do módulo virando branco.

`m06` (A Foto) acontece na Doca Seca (`scripts/world/doca_seca.gd`): cortar o
disjuntor derruba a pele holográfica do chefe por seis segundos, e o Leo precisa
pairar parado na marca até o visor travar. Postar a foto toca a cena `office`
(a reação do vilão, sala própria, não a `sovereign`).

`m07` (Resposta) usa `scripts/world/missile.gd`: três mísseis saem da doca em
rotas e tempos diferentes (escola, posto, transformador). O HUD mostra o tempo
até cada alvo; Q abate e o corpo também derruba. Salvar dois já fecha a missão;
se os três chegarem, ela falha com motivo escrito.

Teste headless: `tests/check_missions_567.gd` (percorre as três, confere caixa,
relógio, save e a porcentagem em 70%).

## Missões 8 e 9

`m08` (Delegacia) acontece no 4º DP (`scripts/world/police_station.gd`):
chegar, convencer a Mara no painel de provas (foto e áudio valem 1, mapa 0,
placa de plasma 3 — precisa de 3 pontos), pegar o número de protocolo e
voltar. Não paga dinheiro: credita o protocolo 4471-B e liga a rádio da
polícia no HUD. O tempo muda pelo estilo (Ágil 12, base 15, Pesado 18) e
sobe para 25 se a dívida com o Espinela não foi quitada na M05.

`m09` (Meia-noite) usa `scripts/world/m09_fronts.gd`: três frentes com 150 s
cada (escola em dois passos, três disjuntores da subestação, dois contêineres
da doca). Duas frentes cobertas fecham a missão; a que ficar sem o Leo entra
como perdida no save. Às 00h00 a cena `meianoite` abre com a linha branca de
300 m.

Teste headless: `tests/check_missions_89.gd` (as duas, com 80% e 90%) e
`tests/check_meianoite.gd` (monta o palco da meia-noite).

## Missão 10 — o fecho

`m10` (Sobrecarga) acontece na praça do Banco Cifrão
(`scripts/world/m10_arena.gd`): escadaria, colunas, vidro quebrado, carro em
chamas e a costura ainda aberta no céu. Ao chegar, desce o exoesqueleto do
o chefe (`scripts/world/boss.gd`): 2,20 m, placas roxas e dourado, machado.
A luta tem três fases (100–66%, 66–33%, 33–0%) e a barra do chefe no HUD. O
machado tira casco de quem está na frente e baixo; o golpe no chão só pega
quem está abaixo de 2,6 m, então voar é a defesa. Na fase 3 ele também joga
plasma. Casco zerado falha a missão com motivo na tela.

Ao derrubar o exoesqueleto toca a cena `finale` (palco novo, trilha
`cine_dawn.wav`, sete legendas PT-BR) e depois abre a tela de **Capítulo 1
concluído** com caixa, dívida, protocolo, a frente perdida da M09 e o botão
`VOLTAR AO JOGO` para seguir em jogo livre.

Teste headless: `tests/check_missions_10.gd` (fases, dano de casco, onda que
não pega quem voa, derrota por casco, vitória, 100% e a tela final).

## Ferramentas de teste

F9 (pular para o objetivo), F10 (curto no cabo) e os parâmetros de URL
(`?done=...`, `?mission=...`, `?style=...`, `?cine=...`, `?front=...`) só
funcionam com `?dev=1` na URL. Sem isso a versão publicada começa no menu e
não pula nada.

`?mission=m09&front=school` (ou `sub`, `gate`) cai direto na frente da M09,
olhando para ela, com holofote de teste. Serve para conferir o palco sem andar
1 km a 1 FPS na VM.

## Texturas e custo do cenário

Os mapas de normal, sujeira e poça ficam em `art/textures/` (256×256, gerados
por `tools/gen_textures.py`, sem asset externo). As sombras usam bias 0,015 e
normal bias 2,6: sem a sombra colada no pé e sem serrilhado.

Medida com `tests/check_visual_cost.gd` (rua montada, headless):

| | luzes | com sombra | malhas | triângulos | pck |
|---|---|---|---|---|---|
| antes do 2º lote | 55 | 11 | 653 | 195.264 | 2,77 MB |
| depois | 55 | 11 | 664 | 195.376 | 3,07 MB |

Celular: no link web, se o aparelho tem toque e o jogador nunca escolheu
qualidade, o jogo começa em `medio` (sombra 2048, sem SSIL/volumétrico).

## Cenas cinematográficas

Dez cenas em `data/cutscenes.json` rodam com o autoload `Cinema`
(`scripts/cinema/cinema.gd`): `intro` (Leo na oficina), `montage` (montagem peça
por peça), `takeoff` (primeiro voo), `cable` (chegada ao cabo), `sovereign`
(sala da Sovereign), `office` (a sala do chefe na M06), `claudio_voice` (a voz plena),
`meianoite` (a linha branca) e `escape` (fuga do capítulo).

Cada cena é uma lista de planos com `from`/`to`/`look` (dolly e travelling),
`fov`, `dof`, `shake` e `cues` (falas do Cláudio com tempo, som, efeitos). O
manager pausa o gameplay, esconde o HUD, guarda a posição do jogador e restaura
tudo no fim. `Cinema.play(id)` inicia; `Esc`/`B` pede confirmação e pula.

O visual sai de `CineRig` (barras 2.35:1, grade fria, grão, riscos de
velocidade, legenda, título) e `CineStage` (poeira, holofotes, luz-chave e
recorte, sala da Sovereign). Efeitos pesados seguem `GameState.quality`; em
`gl_compatibility` (web) o DOF e o volumétrico ficam de fora. O motion blur é
simulado por riscos radiais — o Godot não tem motion blur de câmera real.

Teste headless: `tests/check_cinema.gd`. Debug: `F7` percorre as cenas da cena
atual; no navegador, `?cine=sovereign` (ou `cable`, `takeoff`, `escape`) toca a
cena assim que a rua carrega.

## Modelos

`art/models/*.glb` são gerados por `tools/blender/build_models.py` (Blender
headless, `bpy`). Para regerar:

```bash
blender -b --factory-startup -P tools/blender/build_models.py
```

Peças da armadura são objetos separados no GLB (Peito, Elmo, Braco_E…) para o
Godot animar a montagem peça por peça no modelo real.

## Estrutura

```
scenes/      cenas finas (a geometria é montada por script)
scripts/     autoload, ui, world
resources/   (livre para .tres)
art/models   glTF do Blender
art/referencias  especificação de arte dos inimigos
data/        falas do Cláudio (JSON)
tools/       build web, servidor, script do Blender
docs/roteiro roteiro aprovado
```

## Performance: tetos da build web

A build web roda em `gl_compatibility` (renderizador OpenGL, sem SSAO/SSIL/
volumétrico de verdade). O que o código já faz sozinho quando detecta web
(`OS.has_feature("web")`, em `scripts/world/street.gd`):

| Recurso | PC (Forward+) | Web (compatibility) |
|---|---|---|
| Atlas de sombra direcional | 4096 | **2048** |
| Distância máxima de sombra | 70 m | **45 m** |
| Fog volumétrico | ligado no alto | **desligado sempre** |
| SSAO / SSIL | ligados | não existem no renderer |
| Glow (HDR threshold 0,85) | ligado | ligado, barato |
| Granulado de filme (shader tela cheia) | 0,05 | 0,05 |
| Sombras de OmniLight dos postes | off | off (custo) |
| Cone volumétrico do poste | cilindro aditivo | mesmo cilindro |

### Opção de qualidade (`GameState.apply_quality`)

| Item | alto | medio | **baixo** |
|---|---|---|---|
| SSAO | 1,7 | 1,7 | **off** |
| SSIL | 1,0 | off | **off** |
| Glow | on (0,52) | on | **off** |
| Fog volumétrico | on | off | **off** |
| Fog simples | on | on | on |
| Atlas de sombra | 4096 | 2048 | **1024** |
| Granulado de filme | 0,05 | 0,05 | **0,0** |
| Vinheta de dano | on | on | on (é só um quad) |
| Sombra de contato do Leo | on | on | on |
| Cones e poças de luz dos postes | on | on | on |
| Cidade ao longe / NPCs | on | on | on |

A qualidade é trocada em Ajustes e testada headless por
`tests/check_quality.gd` (percorre alto → medio → baixo e imprime o estado
real do `Environment` e do granulado).

**Não medido:** FPS em GPU real. O contador de debug (canto superior, só com
`GameState.DEBUG_TOOLS`) mostra o número; no navegador da VM de
desenvolvimento ele lê 1 FPS porque o rasterizador é de software — não serve
de benchmark.


## Publicação web

Jogo no navegador: https://projeto-cifrao-o-primeiro-voo-4w01pt.freebuff.site/

Hospedado como Freebuff Site (site `91240790-16d2-4975-a63a-f26dcb6c0364`,
ambiente production). O pacote de publicação está em `site/`: `manifest.json`,
`worker.js` e `public/` com o export de `build/web` — o wasm vai em duas partes
por causa do teto de 25 MiB por arquivo e o Worker remonta em `/index.wasm`.
As partes usam a extensão `.bin` (`wasm-part00.bin`): sem extensão o runtime de
assets trata o caminho como rota do SPA e devolve o `index.html`.
O pck tem ~2,7 MB: o preset Web exclui `art/capturas/*` e `tests/*`, então as
capturas de teste (46 MB) não entram no download do jogador.

Atualizar:

```bash
./tools/build_web.sh
# re-sincronizar site/public a partir de build/web e redeploy (ver web/README.md)
```

## Voz

Voz em pt-BR gerada offline com o Piper 1.3 (`tools/gen_voice.py`), 22 kHz mono.
Vozes aprovadas pelo autor: `faber` no Cláudio, `jeff` no Leo, `cadu` na Espinela.

- `audio/voz/*.ogg`: 166 falas (todas as de `data/claudio_lines.json`, as 39
das cutscenes de `data/cutscenes.json` e a cobrança do Espinela na M05).
- `data/voice.json`: mapa `"QUEM|texto"` → arquivo e duração. O autoload `Voice`
lê esse mapa; texto sem entrada fica só na legenda.
- Espinela fala corrido (`length_scale` 0,88 e pausa máxima de 55 ms);
Cláudio e Leo usam o ritmo normal. As demais falas (Cleide, Sovereign, Sarn,
Vavá, o chefe) reaproveitam uma das três vozes, porque o Piper não tem voz
feminina pt-BR.
- Configurações → **VOZ** liga e desliga a fala (padrão ligado, salvo em
`user://settings.cfg`). A voz sai no bus SFX, então o volume dos efeitos vale
para ela.
- Amostras em `art/voz_teste/`: `espinela_tabela.ogg` (antiga, pausada) e
`espinela_tabela_v2.ogg` (nova, corrida).

Regerar tudo: `/tmp/venv/bin/python tools/gen_voice.py` (ou `--missing` para só
o que falta). Teste: `tests/check_voice.gd`.

## Código-fonte neste repositório

O projeto completo (Godot 4.7.2): `scripts/`, `scenes/`, `data/`, `audio/`,
`art/models/`, `docs/roteiro/`, `tools/`, `tests/` e `site/`.

O build web (wasm de 39,5 MB) **não** entra no repositório: o GitHub recusa
arquivo acima de 100 MB e o clone ficaria pesado. O pacote do projeto, com
os mesmos arquivos e sem o build, está em:

https://projeto-cifrao-o-primeiro-voo-4w01pt.freebuff.site/cifrao-fonte.zip

Baixe, descompacte e abra a pasta no Godot 4.7.2. Para gerar o build web de
novo: `./tools/build_web.sh`.
