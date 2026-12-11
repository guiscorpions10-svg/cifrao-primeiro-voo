// Serve o export do Godot. O wasm (39,5 MB) vai em duas partes, porque o deploy
// aceita no máximo 25 MiB por arquivo; aqui as partes viram um único
// /index.wasm. O pck tem 2,3 MB e é servido direto.
//
// Detalhe do runtime: um sub-request em env.ASSETS.fetch(url) devolve o
// index.html (fallback de SPA) em vez do arquivo. Já um request que chega pela
// borda é servido certo. Então as partes são buscadas por HTTP normal, com um
// header que impede o Worker de entrar em loop.
const PARTS = {
  "/index.wasm": { prefix: "/wasm-part", count: 2, type: "application/wasm", ext: ".bin" },
};

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    		const spec = PARTS[url.pathname];
    if (spec) {
      const names = Array.from({ length: spec.count }, (_, i) =>
        "/" + spec.prefix.replace(/^\//, "") + String(i).padStart(2, "0") + spec.ext
      );
      // caminho com extensão: o ASSETS trata como arquivo, não como rota de SPA
      const responses = await Promise.all(
        names.map((n) =>
          env.ASSETS.fetch(
            new Request(new URL(n, url).toString(), {
              method: "GET",
              headers: { accept: "*/*" },
            })
          )
        )
      );
      for (const r of responses) {
        if (!r.ok) return r;
      }
      const parts = await Promise.all(responses.map((r) => r.arrayBuffer()));
      const total = parts.reduce((n, p) => n + p.byteLength, 0);
      const stream = new ReadableStream({
        start(controller) {
          for (const p of parts) controller.enqueue(new Uint8Array(p));
          controller.close();
        },
      });
      return new Response(stream, {
        status: 200,
        headers: {
          "Content-Type": spec.type,
          "Content-Length": String(total),
          "Cache-Control": "public, max-age=86400",
        },
      });
    }
    return env.ASSETS.fetch(request);
  },
};
