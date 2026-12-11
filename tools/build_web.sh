#!/usr/bin/env bash
# Exporta a build web. O projeto em si é Forward+ (PC); a web usa
# gl_compatibility (WebGL2), que é o renderer que roda em navegador.
set -euo pipefail

GODOT="${GODOT:-/tmp/godot/Godot_v4.7.2-stable_linux.x86_64}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if [ ! -x "$GODOT" ]; then
  echo "Godot não encontrado em $GODOT (use GODOT=/caminho/godot)." >&2
  exit 1
fi

mkdir -p build/web
cp project.godot /tmp/cifrao_project.godot.bak
restore() { cp /tmp/cifrao_project.godot.bak project.godot; }
trap restore EXIT

# troca só a linha do renderer, mantém todo o resto (Forward+ no PC)
sed -i 's|^renderer/rendering_method="forward_plus"|renderer/rendering_method="gl_compatibility"|' project.godot

"$GODOT" --headless --path "$ROOT" --export-release "Web" "build/web/index.html"

# shim de foco do canvas (o export regenera o index.html a cada build)
python3 - <<'PY'
import pathlib
html = pathlib.Path("build/web/index.html")
shim = pathlib.Path("tools/web_input_fix.js").read_text()
text = html.read_text()
if "web_input_fix" in text:
    print("shim já presente")
else:
    tag = "<script>\n/* web_input_fix */\n%s\n</script>\n" % shim
    text = text.replace("</body>", tag + "</body>")
    html.write_text(text)
    print("shim de foco injetado")
PY
echo "--- build web pronta em build/web/ ---"
ls -la build/web | head -20
