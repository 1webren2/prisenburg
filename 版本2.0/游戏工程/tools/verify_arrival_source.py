from pathlib import Path
import hashlib,json,zipfile,xml.etree.ElementTree as ET
from dialogue_adaptation import adapt, entries, read_seconds
p=Path(__file__).resolve().parents[1]
s=json.loads((p/'data/opening_arrival.json').read_text('utf-8'))
from opening_source_style import source_version
s=source_version(s)
source=p.parents[1]/s['source']
assert hashlib.sha256(source.read_bytes()).hexdigest()==s['source_sha256']
with zipfile.ZipFile(source) as z:root=ET.fromstring(z.read('word/document.xml'))
ns={'w':'http://schemas.openxmlformats.org/wordprocessingml/2006/main'}
paras=[''.join(t.text or '' for t in x.findall('.//w:t',ns)) for x in root.findall('.//w:p',ns)]
assert [line['source_paragraph'] for line in s['lines']]==[i for i in range(61,111) if i not in (68,76,89,102,109)]
for line in s['lines']:
 speaker,text=paras[line['source_paragraph']].split('：',1)
 expected=adapt('opening_arrival',line['source_paragraph'],speaker,text)
 assert (line['speaker'],line['text'])==(speaker,expected)
 assert line['read_seconds']==read_seconds(expected,expected!=text)
 assert 'choices' not in line
assert s['narration_adaptations']==entries('opening_arrival')
print('ARRIVAL SOURCE PASS: 45 source cues + approved narration adaptations; order and original DOCX hash verified')
