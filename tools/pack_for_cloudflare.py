"""Готовит сборку для Cloudflare: там файл не больше 25 МиБ, поэтому index.wasm и index.pck режутся на части.

Браузер склеивает части на лету, движок получает те же файлы байт в байт.
Запуск после экспорта: python3 tools/pack_for_cloudflare.py export/web export/cloudflare
"""
import json
import pathlib
import shutil
import sys

LIMIT = 25 * 1024 * 1024
PART = 16 * 1024 * 1024

src, out = map(pathlib.Path, sys.argv[1:3])
if out.exists():
    shutil.rmtree(out)
out.mkdir(parents=True)
for name in ("index.js", "index.audio.worklet.js", "index.audio.position.worklet.js"):
    shutil.copy(src / name, out / name)

parts = {}
for name in ("index.wasm", "index.pck"):
    data = (src / name).read_bytes()
    if len(data) <= LIMIT:
        shutil.copy(src / name, out / name)
        continue
    stem, kind = name.split(".")
    parts[name] = []
    for i in range(0, len(data), PART):
        # Расширение остаётся прежним, чтобы Cloudflare сжимал части .wasm при отдаче.
        parts[name].append(f"{stem}.part{len(parts[name]) + 1}.{kind}")
        (out / parts[name][-1]).write_bytes(data[i:i + PART])

glue = """<script>
{
const parts = %s, load = window.fetch.bind(window);
window.fetch = async (url, init) => {
	if (!Object.hasOwn(parts, url)) return load(url, init);
	const answers = await Promise.all(parts[url].map((part) => load(part, init)));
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
	return new Response(body, {headers: {'Content-Type': url.endsWith('.wasm') ? 'application/wasm' : 'application/octet-stream'}});
};
}
</script>
""" % json.dumps(parts)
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
