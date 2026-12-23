"""Готовит сборку для Cloudflare: там файл не больше 25 МиБ, поэтому index.wasm режется на части.

Браузер склеивает части на лету, движок получает тот же файл байт в байт.
Запуск после экспорта: python3 tools/pack_for_cloudflare.py export/web export/cloudflare
"""
import pathlib
import shutil
import sys

LIMIT = 25 * 1024 * 1024
PART = 16 * 1024 * 1024

src, out = map(pathlib.Path, sys.argv[1:3])
if out.exists():
    shutil.rmtree(out)
out.mkdir(parents=True)
for name in ("index.js", "index.pck", "index.audio.worklet.js", "index.audio.position.worklet.js"):
    shutil.copy(src / name, out / name)

wasm = (src / "index.wasm").read_bytes()
parts = []
for i in range(0, len(wasm), PART):
    # Расширение .wasm оставлено, чтобы Cloudflare сжимал части при отдаче.
    parts.append(f"index.part{len(parts) + 1}.wasm")
    (out / parts[-1]).write_bytes(wasm[i:i + PART])

glue = """<script>
{
const parts = %s, load = window.fetch.bind(window);
window.fetch = async (url, init) => {
	if (url !== 'index.wasm') return load(url, init);
	const answers = await Promise.all(parts.map((part) => load(part, init)));
	const bad = answers.find((answer) => !answer.ok);
	if (bad) return bad;
	const body = new ReadableStream({
		async start(out) {
			try {
				for (const answer of answers) {
					const reader = answer.body.getReader();
					for (let step; !(step = await reader.read()).done;) out.enqueue(step.value);
				}
				out.close();
			} catch (e) {
				out.error(e);
			}
		},
	});
	return new Response(body, {headers: {'Content-Type': 'application/wasm'}});
};
}
</script>
""" % parts
html = (src / "index.html").read_text()
tag = '<script src="index.js"></script>'
assert tag in html
# Бета-тест есть только на сайте: его серверу негде жить в остальных сборках.
(out / "index.html").write_text(html.replace(tag, glue + '<script src="beta.js"></script>\n' + tag))
root = pathlib.Path(__file__).resolve().parent.parent
for name in ("web/beta/beta.js", "web/beta/beta.css", "web/beta/beta.html", "game/fonts/tavernson_pixel.ttf"):
    shutil.copy(root / name, out / pathlib.Path(name).name)

for file in out.iterdir():
    assert file.stat().st_size <= LIMIT, f"{file.name} больше 25 МиБ"
