# Projeto Cifrão: O Primeiro Voo

Fatia jogável Web do jogo (Godot 4.7.2, renderer `gl_compatibility`).
O jogo roda no navegador, inclusive no celular.

## Endereço

https://guiscorpions10-svg.github.io/cifrao-primeiro-voo/

> Primeira publicação: a branch `gh-pages` é criada pelo script
> `tools/publish_pages.sh` do projeto (o Git não tem credencial neste
> ambiente de publicação). Até lá o endereço responde 404.

## Como é servido

O site é estático: `index.html`, `index.js`, `index.wasm`, `index.pck`,
`index.png` e os worklets de áudio. A build web do Godot **não usa threads**
(`variant/thread_support=false`), então não depende de `SharedArrayBuffer` nem
dos headers COOP/COEP que o GitHub Pages não consegue enviar. Por isso ela abre
no celular sem configuração extra.

## Atualizar depois

```bash
./tools/build_web.sh          # exporta para build/web
./tools/publish_pages.sh      # commita em gh-pages e faz push
```

O Pages republica sozinho em cerca de um minuto. Se o navegador insistir numa
versão antiga, recarregue com cache limpo (o `index.html` é servido com cache
de ~10 min pelo Pages).
