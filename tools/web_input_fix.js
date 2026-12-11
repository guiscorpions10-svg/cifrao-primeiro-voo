// Correção de foco do canvas para o build web.
// O jogo roda dentro de um iframe do preview; se o documento do iframe não
// estiver focado, o teclado vai para a página de fora e o Godot nunca recebe
// W/A/S/D. Este shim garante foco no load, no clique e antes de cada tecla.
(function () {
  function canvas() {
    return document.querySelector("canvas");
  }
  function grab() {
    var c = canvas();
    if (!c) return;
    if (c.tabIndex < 0) c.tabIndex = 0;
    if (document.activeElement !== c) {
      try { c.focus({ preventScroll: true }); } catch (e) { c.focus(); }
    }
    // puxa o foco para dentro do iframe (o pai costuma segurar o foco)
    try { window.focus(); } catch (e) {}
  }

  window.addEventListener("load", function () { setTimeout(grab, 0); });
  document.addEventListener("pointerdown", grab, true);
  document.addEventListener("pointerup", grab, true);
  document.addEventListener("keydown", grab, true);
  window.addEventListener("focus", grab);

  // se o canvas ainda não existe (wasm carregando), tenta de novo por 10 s
  var tries = 0;
  var timer = setInterval(function () {
    tries++;
    if (canvas() || tries > 100) {
      clearInterval(timer);
      grab();
    }
  }, 100);
})();
