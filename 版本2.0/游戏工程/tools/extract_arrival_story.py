from pathlib import Path
import hashlib,json,zipfile,xml.etree.ElementTree as ET
from dialogue_adaptation import adapt, entries, read_seconds
project=Path(__file__).resolve().parents[1]
gate=json.loads((project/'data/opening_gate.json').read_text('utf-8'))
source=project.parents[1]/gate['source']
assert hashlib.sha256(source.read_bytes()).hexdigest()==gate['source_sha256']
with zipfile.ZipFile(source) as z:root=ET.fromstring(z.read('word/document.xml'))
ns={'w':'http://schemas.openxmlformats.org/wordprocessingml/2006/main'}
paragraphs=[''.join(t.text or '' for t in p.findall('.//w:t',ns)) for p in root.findall('.//w:p',ns)]
events={61:'courtyard_walk',67:'maids_watch',69:'hall_walk',73:'salute',82:'lift_child',103:'return_child',108:'leave_hall',110:'portrait_look'}
lines=[]
for i in range(61,111):
 if i in (68,76,89,102,109):continue
 speaker,text=paragraphs[i].split('：',1)
 adapted=adapt('opening_arrival',i,speaker,text)
 if adapted is None: continue
 lines.append(dict(id=f'arrival_{i}',speaker=speaker,text=adapted,kind='narration' if speaker=='旁白' else 'dialogue',section='courtyard' if i<69 else 'hall',source_paragraph=i,read_seconds=read_seconds(adapted,adapted!=text),**({'on_enter':events[i]} if i in events else {})))
data=dict(id='opening_arrival',text_status='author_confirmed_script',source=gate['source'],source_sha256=gate['source_sha256'],scope='Confirmed paragraphs61-110, excluding five headings; no new dialogue.',lines=lines)
data['narration_adaptations']=entries('opening_arrival')
data['text_status']='author_script_with_authorized_narration_adaptation'
print('EXTRACTED',len(lines),'arrival cues')

from opening_source_style import apply
apply(data)
(project / "data" / (data["id"]+".json")).write_text(json.dumps(data,ensure_ascii=False,indent=2)+"\n", "utf-8")
