# Experiência, Telas e Produção

## Fluxo de telas

```
Menu → Criação (nome + estilo) → Oficina → Mapa → Briefing → Missão → Resultado → Oficina ...
                                                                    ↓
                                                                  Falha → repetir / seguir
                                                                    ↓
                                                          M10 → Epílogo (fecho do cap. 1)
```

Dez telas no total. Nenhuma delas é 3D com o jogador andando sem propósito: oficina e mapa são o hub, e o hub é onde o jogador gasta tempo e dinheiro.

## 1. Menu

Fundo 3D vivo: a oficina com a armadura no cavalete, luz de lâmpada pendurada balançando, rádio ligada baixinho. Botões: **Continuar**, **Novo jogo**, **Opções**, **Sair**.

Se existe save, o botão "Continuar" mostra a hora do save: "22h42 — Vila Zinco". É a primeira vez que o relógio aparece, e ele já assusta.

## 2. Criação

Uma tela, dois campos, sem tutorial.

**Nome.** Campo de texto com "Leo" pré-digitado, cursor piscando. Máximo 12 caracteres. É o nome que o Cláudio, a Cleide, o Vavá e o post da M06 usam. Um aviso embaixo: *"Seu nome vai aparecer na cidade."*

**Estilo.** Três bancadas lado a lado na garagem, cada uma com a armadura montada e uma animação em loop de 6 s:

| Bancada | O que o jogador vê | O que a legenda diz |
|---|---|---|
| Furtivo | Armadura preta fosca, sem chama, pairando sem fazer barulho; um mosquito passa e não desvia | "Ninguém te ouve." |
| Pesado | Armadura de chapa grossa, pousando e rachando o piso; empurra uma prensa de 2 t | "Ninguém te move." |
| Ágil | Carcaça laranja do cortador de grama aparecendo, subindo em 1,2 s e saindo do quadro | "Ninguém te alcança." |

Confirmar → cena de 8 s: o Leo fecha o peitoral, o visor acende, o Cláudio fala pela primeira vez. Sem narração, sem texto de abertura, sem "em um mundo...".

## 3. HUD

Minimalista, sujo, analógico. Nada de interface de ficção científica: os mostradores parecem remendados, com fonte de multímetro.

| Elemento | Onde | Comportamento |
|---|---|---|
| Bateria/tanque | Canto inferior esquerdo | Barra segmentada em 6 células. Abaixo, segundos restantes. Pisca em 20%. |
| Casco | Canto inferior direito | Silhueta da armadura com 5 zonas. Zona vermelha = peça em risco. |
| Relógio | Canto superior central | 24h. Âmbar às 22h, vermelho às 23h30. Cresce 2 px. |
| Medidor de ruído | Lateral esquerda | Só no Furtivo e no Ágil. Cinco traços. |
| Objetivo | Canto superior esquerdo | Uma linha, nunca duas. |
| Cláudio | Faixa inferior | Linha de texto curta, com a voz. Sem retrato, sem ícone. |
| Rádio da polícia | Faixa inferior, após M08 | Toca baixo, com chiado. Aparece legendado. |

Regra: o HUD desaparece por completo em 3 s sem input e volta com qualquer movimento. Em missão de espiar (M03), ele já começa apagado.

## 4. Oficina (o hub)

O galpão em 3D, navegável a pé. O jogador anda 6 m entre quatro estações:

1. **Bancada de montagem** — monta e instala peça. É o único lugar onde se equipa a armadura.
2. **Torno** — upgrades nível 2 e 3. Riscado se a dívida não foi paga.
3. **Mesa do Cláudio** — módulo de voz, diagnóstico, upgrade do assistente.
4. **Porta** — sair para o mapa.

**Animação de construção (obrigatória para toda melhoria paga).** Nunca é só um menu confirmando.

| Fase | Duração | O que acontece |
|---|---|---|
| 1. Escolha | — | O jogador seleciona o upgrade. Custo aparece na bancada, não em pop-up. |
| 2. Busca | 1,5 s | O Leo pega a peça na caixa certa (a caixa tem etiqueta escrita à mão). |
| 3. Montagem | 3 a 5 s | Câmera fechada no torno/parafusadeira. Faísca, fumaça, o Leo soprando. Ele ergue a peça contra a luz para conferir. |
| 4. Teste | 1 a 2 s | A peça nova liga. O propulsor dá um tiro curto, o visor pisca, o casco emite um "toc" de chapa. |
| 5. Cláudio | 1 s | Comentário curto, sempre específico à peça comprada. |

Custo de tempo: 6 min de relógio por peça. O jogador vê a hora avançar na parede da oficina — tem um relógio de cozinha acima da porta, e é ele que o jogador olha.

**A dívida na oficina.** Um caderno aberto na bancada com o valor em aberto escrito a caneta. Quando o Leo quita, o Cláudio risca a linha e o caderno fecha. Ele não comemora. A câmera só mostra o caderno fechando.

## 5. Mapa

Vista aérea estilizada da cidade em 2D isométrico, com o traço de planta de engenharia, desenhado por cima do 3D real.

**Marcadores:**

| Ícone | Significado |
|---|---|
| Cifrão | Missão principal disponível |
| Ferramenta | Bico (trabalho repetível, 8 min) |
| Casa | Oficina (equipar, construir, salvar) |
| Ponto de interrogação | Lugar descoberto sem missão (a Doca antes da M06, o Morro depois) |
| Triângulo vermelho | Patrulha da Sovereign (a partir da M06) |
| Cruz | Frente em perigo (só na M09) |

O relógio fica no canto, maior que no HUD, e o deslocamento é mostrado em minutos antes de confirmar: "Vila Esperança — 2 min de voo, 11 min a pé". O mapa é o lugar onde o jogador sente que o tempo é finito.

## 6. Briefing

Uma tela só, três blocos:

1. **O que o Leo sabe** — duas linhas, na voz dele.
2. **O que o Cláudio calcula** — tanque, distância, risco, sempre com uma recomendação que o jogador pode ignorar.
3. **O que pode dar errado** — nunca revelado. Em vez disso: "O Cláudio não sabe o que tem lá."

Botões: **Ir** e **Voltar**. Nada de "carregar". A câmera corta direto para o Leo saindo pelo portão de enrolar.

## 7. Resultado

Painel de 4 s, com o Cláudio lendo:

- Tempo gasto e hora atual.
- O que entrou (R$, kg, peça).
- O que saiu (casco, bateria, peça perdida).
- Uma linha de consequência narrativa, sempre seca: "A torre continua de pé. O cofre não."

Sem estrelas, sem nota, sem "S". A avaliação é o que o jogador tem no bolso e no relógio.

## 8. A tela do post (M06)

Interior de um celular quebrado, na mão do Leo, com a câmera do jogo mostrando a armadura por trás. Interface de rede social fictícia ("Mural"), com a foto escolhida, três legendas prontas e a opção de escrever.

O jogo **para** e espera. O botão "postar" é do jogador. Depois do toque: 2 s de nada. Então o contador começa a subir, e o Cláudio começa a ler em voz alta os comentários mais absurdos. Essa tela é o ponto onde o capítulo vira.

## 9. Falha

Não é tela vermelha de game over. É o visor apagando com o Leo no chão e três opções:

- **Tentar de novo** (−5 min).
- **Seguir assim** (perde o objetivo principal da missão, ganha 10 min de penalidade, a história continua).
- **Voltar para a oficina** (−10 min).

O relógio continua correndo enquanto o jogador decide. É cruel de propósito e é explicado uma vez, no briefing da M01.

## 10. Epílogo

Amanhecer na Vila Zinco. Sem texto narrado. Cinco planos:

1. A marca de calor no asfalto, 40 m, ainda tremendo o ar.
2. A armadura de joelhos na oficina, com o peito amassado para dentro, e o Leo dormindo no chão ao lado dela.
3. O celular na bancada: 4,1 milhões de visualizações, 91 mil comentários, uma notificação da prefeitura.
4. O rádio do Vavá: "Nove da manhã. A cidade amanheceu com uma linha branca no céu e um menino no trending."
5. A tela corta para preto na mensagem do capítulo 2.

Sem créditos longos. Cartão final: **"Capítulo 2 — em produção."**

## Mobile

O jogo é o mesmo nos dois lugares, com três diferenças.

| Elemento | PC | Celular |
|---|---|---|
| Movimento | WASD + mouse | Analógico virtual esquerdo |
| Câmera | Mouse | Arrastar na metade direita |
| Voo/impulso | Shift + Espaço | Botão grande à direita, com anel de bateria em volta |
| Gancho | E | Botão acima do impulso |
| Ataque | Botão esquerdo / Q | Botão à esquerda do impulso |
| Postar (M06) | Clique | Toque |

- Alvos de toque: mínimo 56 px, com 8 px de folga.
- Sem botão de "correr" separado: inclinar o analógico já inclina o corpo.
- Tremor de câmera reduzido em 50% no celular (causa enjoo em tela pequena).
- Pausa automática ao perder foco.

## Direção de arte

**Realista, com graxa.** Nada de cartoon, nada de cel-shading, nada de universo limpo.

- Paleta: zinco, ferrugem, asfalto molhado, sódio laranja de poste, e um branco frio que só existe na tecnologia alienígena.
- Textura: chapa amassada com marca de solda visível, parafuso de tamanho errado, fita isolante em cabo novo. A armadura tem 3 estágios de sujeira acumulada ao longo do capítulo.
- O alienígena é o único elemento limpo do jogo, e é isso que o torna errado na cena.
- Iluminação: sol baixo, poste de sódio, fogo. Nada de neon azul genérico.
- Referência de câmera: teleobjetiva nas cenas de conversa (comprime o fundo, deixa o vilão perto), grande angular no voo.

## Performance no celular

Orçamento para 30 fps estáveis em aparelho de 2021 (Snapdragon 778 / A13):

| Item | Limite |
|---|---|
| Triângulos por frame | 180 mil |
| Draw calls | 220 |
| Luzes dinâmicas | 2 (sol + propulsor), resto fake |
| Texturas | 2 GB de VRAM; 512 px no que é visto de longe |
| Sombra | Uma cascata, 1024, só no que está a 40 m |
| Partículas | 400 no ar; fogo do propulsor é shader, não partícula |
| Cidade | LOD em 3 níveis; prédio a mais de 300 m é placa |

Regras de produção:
- O fogo do propulsor é a coisa mais cara do jogo. No celular, vira cone com shader e uma luz fake pintada no chão.
- Vidro da torre: um material, um cubemap, nada de reflexão em tempo real.
- A multidão da M09 são 12 modelos com 4 variações de cor, nunca 60.
- Testar em aparelho real desde a primeira missão jogável. Emulador mente.

## Acessibilidade

- Legendas com tamanho ajustável e fundo preto 70%.
- Opção "sem tremor de câmera".
- Opção "voo assistido": o traje nivela sozinho ao soltar o direcional (reduz a dificuldade de tanque, não a de combate).
- Remapeamento completo de teclas e botões.
- Modo daltônico para o medidor de ruído (usa forma, não só cor).
- Aviso de flash na M04 e na M10, com opção de reduzir.
- Nenhum objetivo depende de áudio: o Cláudio sempre legenda o que fala.

## O que o jogador deve sentir, por tela

| Tela | Sentimento |
|---|---|
| Criação | "Isso é meu. Eu escolhi o corpo." |
| Oficina | "Estou consertando a minha vida com as mãos." |
| Mapa | "Não vai dar tempo." |
| Briefing | "Eu vou fazer isso mesmo." |
| Voo | "Eu não devia estar voando. É ótimo." |
| M03 | "Eu não devia estar vendo isso." |
| M06 | "Agora todo mundo viu." |
| M08 | "Ninguém vai acreditar em mim." |
| M09 | "Eu escolhi. E alguém pagou." |
| M10 | "Não tem mais ninguém." |
| Epílogo | "Ele continua lá." |
