from pathlib import Path
import hashlib
import json
import zipfile
import xml.etree.ElementTree as ET
from dialogue_adaptation import adapt, entries, read_seconds

project = Path(__file__).resolve().parents[1]
story = json.loads((project / 'data/opening_bedroom.json').read_text('utf-8'))
from opening_source_style import source_version
story=source_version(story)
source = project.parents[1] / story['source']
assert hashlib.sha256(source.read_bytes()).hexdigest() == story['source_sha256']
with zipfile.ZipFile(source) as archive:
    root = ET.fromstring(archive.read('word/document.xml'))
ns = {'w': 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'}
paragraphs = [''.join(t.text or '' for t in p.findall('.//w:t', ns)) for p in root.findall('.//w:p', ns)]
expected = [[112, 113], list(range(115, 124)), list(range(133, 137)), list(range(139, 143)),
            [149, 150, 152, 153, 154], [156], list(range(160, 165)), list(range(166, 171)), list(range(172, 182))]
correction = '二楼是厨师长、糕点师、大人的药师和管家先生住的地方，而三楼是大人以及伊莎贝尔小姐居住的地方，现在又加上了西比拉小姐。'
for i, (node, indices) in enumerate(zip(story['nodes'], expected)):
    assert 'choices' not in node
    assert [line['source_paragraph'] for line in node['lines']] == indices
    if i + 1 < len(story['nodes']):
        assert node['next'] == story['nodes'][i + 1]['id']
    for line in node['lines']:
        speaker, text = paragraphs[line['source_paragraph']].split('：', 1)
        assert line['speaker'] == speaker
        edited=adapt('opening_bedroom',line['source_paragraph'],speaker,text)
        assert line['text'] == (correction if line['source_paragraph'] == 154 else edited)
        assert line['read_seconds']==read_seconds(line['text'],line['source_paragraph']!=154 and edited!=text)
        markers = [line['text'].index(action['at']) for action in line.get('actions', [])]
        assert markers == sorted(markers)
assert len(story['nodes']) == len(expected) == 9
assert sum(len(n['lines']) for n in story['nodes']) == 45
assert story['narration_adaptations']==entries('opening_bedroom')
for entry in entries('opening_bedroom'):
    assert entry['original']==paragraphs[entry['source_paragraph']].split('：',1)[1]
adaptation, = story['adaptations']
assert adaptation['source_paragraph'] == 154
assert adaptation['original'] == paragraphs[154].split('：', 1)[1]
assert adaptation['text'] == correction
assert story['continuity']['brown_residence_floor'] == 2
print('BEDROOM SOURCE PASS: 45 source cues + approved narration adaptations + floor correction; 2 pure attribution cues removed; action markers and original DOCX verified')
