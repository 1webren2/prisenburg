"""Extract the next confirmed scene; never edits the author's DOCX."""
from pathlib import Path
import hashlib
import json
import xml.etree.ElementTree as ET
import zipfile

project = Path(__file__).resolve().parents[1]
repository = project.parents[1]
opening = json.loads((project / 'data/opening_carriage.json').read_text('utf-8'))
source = repository / opening['source']
assert hashlib.sha256(source.read_bytes()).hexdigest() == opening['source_sha256']
with zipfile.ZipFile(source) as document:
    root = ET.fromstring(document.read('word/document.xml'))
ns = {'w': 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'}
paragraphs = [''.join(t.text or '' for t in p.findall('.//w:t', ns)) for p in root.findall('.//w:p', ns)]
events = {26:'disembark', 32:'guard_appears', 37:'offer_handkerchief',
          41:'return_handkerchief', 43:'stow_handkerchief', 46:'look_at_haier',
          53:'umbrella_tilt', 56:'umbrella_recover', 59:'lower_bridge'}
lines = []
for i in range(26, 60):
    if i in (34, 45):
        continue
    speaker, text = paragraphs[i].split('：', 1)
    lines.append(dict(id=f'gate_{i:02d}', speaker=speaker, text=text,
                      kind='narration' if speaker == '旁白' else 'dialogue',
                      section='gate' if i < 35 else ('bridge' if i < 46 else 'haier'),
                      source_paragraph=i, read_seconds=round(max(5, len(text)/7+1.5), 2),
                      **({'on_enter':events[i]} if i in events else {})))
data = dict(id='opening_gate', text_status='author_confirmed_script',
            source=opening['source'], source_sha256=opening['source_sha256'],
            scope='Author paragraphs 26-59, excluding section headings 34 and 45. Ends at crossing into the outer courtyard.',
            lines=lines)
print(f'EXTRACTED: {len(lines)} source gate cues; applying approved runtime adaptation')

from opening_source_style import apply
apply(data)
(project / "data" / (data["id"]+".json")).write_text(json.dumps(data,ensure_ascii=False,indent=2)+"\n", "utf-8")
