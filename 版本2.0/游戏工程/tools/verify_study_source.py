"""Independent read-only source, action and sequence verification."""
from pathlib import Path
import hashlib, json, zipfile
import xml.etree.ElementTree as ET
p=Path(__file__).resolve().parents[1]
data=json.loads((p/'data/opening_study.json').read_text('utf-8'))
from opening_source_style import source_version
data=source_version(data)
source=p.parents[1]/data['source']
assert data['source_sha256']=='04a122b877363bac9019d17cf93077147b2c8cd0f19829f31fb7b14218373575'
assert hashlib.sha256(source.read_bytes()).hexdigest()==data['source_sha256']
with zipfile.ZipFile(source) as z: root=ET.fromstring(z.read('word/document.xml'))
ns={'w':'http://schemas.openxmlformats.org/wordprocessingml/2006/main'}
ps=[''.join(t.text or '' for t in x.findall('.//w:t',ns)) for x in root.findall('.//w:p',ns)]
node,=data['nodes']
assert node['id']==data['entry']=='b8_study_diary'
assert [c['source_paragraph'] for c in node['lines']]==list(range(183,192))+[191,192,192]
assert [c['id'] for c in node['lines']]==[f'study_{i}' for i in range(183,192)]+['study_191_instruction','study_192_reply','study_192']
manifest=json.loads((p/'data/adaptations/study_dialogue_v1.json').read_text('utf-8'))
assert len(manifest['originals'])==10 and len(manifest['entries'])==12
assert manifest['source_sha256']==data['source_sha256']
for original in manifest['originals']:
    assert (original['speaker'],original['text'])==tuple(ps[original['source_paragraph']].split('：',1))
assert manifest['continuity_reference']==dict(source_paragraph=199,text=ps[199])
assert data['text_status']=='authorized_game_dialogue_adaptation'
expected={183:['approach','knock_study'],184:['enter_study'],189:['nod'],191:['give_book'],192:['leave_study','close_study']}
for cue,approved in zip(node['lines'],manifest['entries']):
    i=cue['source_paragraph']
    for key in ['id','source_paragraph','speaker','text']: assert cue[key]==approved[key]
    assert not cue.get('choices')
    acts=cue.get('actions',[])
    assert acts==approved['actions']
    assert [a['event'] for a in acts]==(expected.get(i,[]) if cue['id']==f'study_{i}' else [])
    positions=[cue['text'].index(a['at']) for a in acts]
    assert positions==sorted(positions)
    assert cue['read_seconds']==round(max(2.4,len(cue['text'])/7+1.2),2)
assert node['ending']=='写下第一篇手记'
by_id={c['id']:c for c in node['lines']}
assert by_id['study_184']['speaker']=='奥布里' and by_id['study_184']['text']=='请进。'
assert by_id['study_191_instruction']['speaker']=='奥布里'
assert '放回我的桌边' in by_id['study_191_instruction']['text']
assert not any('不会看' in c['text'] for c in node['lines'])
assert by_id['study_192_reply']['text']=='是，大人。'
print('STUDY SOURCE PASS: 12 approved runtime cues; 10 original references and diary continuity verified; source DOCX unchanged')
