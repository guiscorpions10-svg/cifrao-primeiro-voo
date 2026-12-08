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
