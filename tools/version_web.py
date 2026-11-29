"""Give the classic Godot web loader and its network assets one release identifier."""
from hashlib import sha256
from pathlib import Path
import re

docs = Path(__file__).resolve().parents[1] / 'docs'
digest = sha256()
for path in sorted(docs.glob('index.*')):
    if path.suffix in ('.html', '.js', '.wasm', '.pck'):
        digest.update(path.read_bytes())
loader = docs / 'index.js'
source = loader.read_text()
# Keep virtual filesystem names unchanged. Version only the URLs sent to the network.
fetch = 'return fetch(file).then('
if source.count(fetch) != 1:
    raise ValueError('Controleer de netwerkloader van deze Godot-versie.')
source = source.replace(fetch, 'return fetch(gameAsset(file)).then(')
source, count = re.subn(r'return (\x60\$\{loadPath\}\.[^\x60]+\x60);', r'return gameAsset(\1);', source)
if count < 4:
    raise ValueError('Controleer de URL’s voor Godot-audio en WebAssembly.')
loader.write_text(source)
page = docs / 'index.html'
page.write_text(page.read_text().replace('MONSTEREILAND_BUILD_ID', digest.hexdigest()[:16]))
