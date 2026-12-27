"""Apply the approved 2.0 study adaptation; preserve source bytes and references."""
from pathlib import Path
import hashlib, json, zipfile
import xml.etree.ElementTree as ET

PROJECT = Path(__file__).resolve().parents[1]
base = json.loads((PROJECT / 'data/opening_bedroom.json').read_text('utf-8'))
source = PROJECT.parents[1] / base['source']
assert hashlib.sha256(source.read_bytes()).hexdigest() == base['source_sha256']
with zipfile.ZipFile(source) as archive:
    root = ET.fromstring(archive.read('word/document.xml'))
ns = {'w': 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'}
paragraphs = [''.join(t.text or '' for t in p.findall('.//w:t', ns)) for p in root.findall('.//w:p', ns)]
manifest=json.loads((PROJECT/'data/adaptations/study_dialogue_v1.json').read_text('utf-8'))
assert manifest['source_sha256']==base['source_sha256']
for original in manifest['originals']:
    assert (original['speaker'],original['text'])==tuple(paragraphs[original['source_paragraph']].split('：',1))
assert manifest['continuity_reference']['text']==paragraphs[199]
lines = []
for entry in manifest['entries']:
    speaker,text=entry['speaker'],entry['text']
    line = dict(id=entry['id'], source_paragraph=entry['source_paragraph'], speaker=speaker, text=text,
                kind='narration' if speaker=='旁白' else 'dialogue',
                read_seconds=round(max(2.4,len(text)/7+1.2),2))
    if entry['actions']:
        line['actions'] = entry['actions']
    lines.append(line)
data = dict(id='opening_study',source=base['source'],source_sha256=base['source_sha256'],
            text_status='authorized_game_dialogue_adaptation',entry='b8_study_diary',
            adaptation_file='data/adaptations/study_dialogue_v1.json',
            nodes=[dict(id='b8_study_diary',title='第一夜 · 书房里的吩咐',lines=lines,
                        ending='写下第一篇手记')])
print('EXTRACTED: 12 approved study cues, with original source references')

# Apply the latest authorized 2.0 runtime layer after source extraction.
from opening_source_style import apply
apply(data)
(PROJECT / "data" / (data["id"]+".json")).write_text(json.dumps(data,ensure_ascii=False,indent=2)+"\n", "utf-8")
