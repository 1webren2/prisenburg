"""Validate the gate scene against the unchanged confirmed author's DOCX."""
from pathlib import Path
import hashlib
import json
import xml.etree.ElementTree as ET
import zipfile

project = Path(__file__).resolve().parents[1]
repository = project.parents[1]
story = json.loads((project/'data/opening_gate.json').read_text('utf-8'))
from opening_source_style import source_version
story=source_version(story)
source = repository/story['source']
assert hashlib.sha256(source.read_bytes()).hexdigest() == story['source_sha256']
with zipfile.ZipFile(source) as document:
    root = ET.fromstring(document.read('word/document.xml'))
ns = {'w':'http://schemas.openxmlformats.org/wordprocessingml/2006/main'}
paragraphs = [''.join(t.text or '' for t in p.findall('.//w:t',ns)) for p in root.findall('.//w:p',ns)]
assert [line['source_paragraph'] for line in story['lines']] == [i for i in range(26,60) if i not in (34,45)]
for line in story['lines']:
    speaker,text = paragraphs[line['source_paragraph']].split('：',1)
    assert (speaker,text) == (line['speaker'],line['text']),line['id']
    assert line['kind'] == ('narration' if speaker == '旁白' else 'dialogue')
    assert 'choices' not in line
events = {line['source_paragraph']:line['on_enter'] for line in story['lines'] if 'on_enter' in line}
assert events == {26:'disembark',32:'guard_appears',37:'offer_handkerchief',41:'return_handkerchief',43:'stow_handkerchief',46:'look_at_haier',53:'umbrella_tilt',56:'umbrella_recover',59:'lower_bridge'}
print('GATE SOURCE PASS: 32 source cues + approved runtime adaptation, complete source order and nine correctly placed events; DOCX unchanged')
