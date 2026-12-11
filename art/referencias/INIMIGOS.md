# Referências de inimigos

O autor anexou duas imagens na conversa, mas elas não chegaram ao disco desta
máquina (não existe arquivo de anexo no sandbox). Este arquivo registra a
especificação para a arte não se perder; as imagens devem ser salvas aqui como
`inimigos-elenco.jpg` (os três primeiros) e `boss-capitulo-2.jpg` (o gigante na
cidade ao anoitecer).

## Escala e leitura

| Inimigo | Altura | Material | Arma | Entra na fatia? |
|---|---|---|---|---|
| Básico | 1,70 m | armadura preta fosca, visor ciano | fuzil compacto | **sim** (implementado) |
| Avançado | 1,80 m | armadura prateada polida, blindagem de ombro, capa curta | lança com ponta de energia | não (próxima fatia) |
| Boss cap. 1 | 2,20 m | roxo e dourado, capa longa, núcleos magenta | machado de plasma | não |
| Boss cap. 2 | 4,40 m | prata azulado, núcleos azuis, capa | lança elétrica | **não** — só referência guardada |

## Básico — como está no código

- Cápsula de colisão: raio 0,30 m, altura 1,70 m (`scripts/world/enemy_basic.gd`).
- Material do corpo: `Color(0.045, 0.05, 0.06)`, metallic 0,65, roughness 0,42.
- Visor: caixa 0,20 × 0,05 × 0,06 m, emissivo ciano `Color(0.15, 0.85, 1.0)`,
  energia 3,0 (sobe para 6,0 no instante em que ele percebe o Leo).
- Fuzil: caixa 0,08 × 0,09 × 0,62 m no lado direito, boca em `muzzle`.
- Silhueta de leitura: ombreiras retangulares, sem capa — a capa é do avançado.

## Regra de arte

O inimigo é o único elemento "limpo" da cidade: superfície sem graxa, sem
ferrugem, sem remendo. O contraste com a sucata do Leo é a leitura de "isso não
é daqui". Quando o modelo definitivo chegar, manter essa regra de material e a
escala exata — o combate, a câmera e a mira já estão calibrados nela.
