"""Готовит сборку для ссылки на claude.ai: там не отдают .pck, поэтому он кладётся в pack.js.

Запуск после экспорта: python3 tools/pack_for_link.py export/web export/link
"""
import base64
import pathlib
import shutil
import sys

src, out = map(pathlib.Path, sys.argv[1:3])
out.mkdir(parents=True, exist_ok=True)
for name in ("index.js", "index.wasm", "index.audio.worklet.js", "index.audio.position.worklet.js"):
    shutil.copy(src / name, out / name)
data = base64.b64encode((src / "index.pck").read_bytes()).decode()
(out / "pack.js").write_text(f'window.BOB_PACK = "{data}";\n')
html = (src / "index.html").read_text()
tag = '<script src="index.js"></script>'
assert tag in html
(out / "index.html").write_text(html.replace(tag, tag + '\n<script src="pack.js"></script>'))
