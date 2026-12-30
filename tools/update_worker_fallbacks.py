from pathlib import Path
import json

path = Path('tests/unit/render_assets.gd')
text = path.read_text(encoding='utf-8-sig')
old = '''\t\t\t\tvar requested=(kind+"/" if race>=2 else prefix)+source\n'''
new = '''\t\t\t\tvar requested=(kind+"/" if race>=1 else prefix)+source\n'''
if old not in text:
    raise SystemExit('test requested anchor not found')
path.write_text(text.replace(old,new,1), encoding='utf-8', newline='')

manifest_path = Path('artifacts/fallback-assets.json')
data = json.loads(manifest_path.read_text(encoding='utf-8-sig'))
data = [entry for entry in data if not str(entry.get('content_id','')).endswith('_worker')]
manifest_path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n', encoding='utf-8', newline='')
print('updated render asset expectations and removed resolved worker fallbacks')
