"""Verify new gameplay adaptations against unchanged sources and explicit deltas."""
from pathlib import Path
import hashlib,json,zipfile,xml.etree.ElementTree as ET
P=Path(__file__).resolve().parents[1]
def read(name):return json.loads((P/name).read_text('utf-8'))
change=read('data/play/bedroom_visit_changes.json')
assert change['before']==read('data/opening_bedroom.json')
assert change['after']==read('data/play/bedroom_visit.json')
assert '2026-11-22' in change['authority']
notes=read('data/play/first_day.json')
source=(P/notes['source']).resolve()
assert hashlib.sha256(source.read_bytes()).hexdigest()==notes['sha256']
with zipfile.ZipFile(source) as z:r=ET.fromstring(z.read('word/document.xml'))
ns={'w':'http://schemas.openxmlformats.org/wordprocessingml/2006/main'}
paras=[''.join(t.text or '' for t in p.findall('.//w:t',ns)) for p in r.findall('.//w:p',ns)]
for e in notes['diary']:assert e['text']==paras[e['source_paragraph']]
for e in notes['preparation']:assert e['text']==paras[e['source_paragraph']].split('：',1)[-1]
content=read('data/play/chapter_dialogues.json')
for f,h in content['sources'].items():assert hashlib.sha256((P/f).read_bytes()).hexdigest()==h
novel=(P/'../../act2/source/普里森堡第二章.txt').read_text('utf-8')
allowed=['西比拉小姐，请跟我来。我带您去书房。']
classroom_adaptation={
 'class_intervention': {
  '伊莎贝尔小姐，上课的时候，请称呼我为克莱尔老师。小姐方才答得出来，怎么现在连试也不肯试了？',
 },
 'lesson_end': {
  '伊莎贝尔小姐，称呼先讲到这里。您坐了许久，我们歇一歇。',
  '我念一小段，小姐听着就好。这一页讲的是神最初造人的事。',
 },
}
spoken=0
for name,block in content['blocks'].items():
 for who,text in block:
  if who not in ['旁白','事务']:
   assert text in novel or text in allowed or text in classroom_adaptation.get(name,()),(who,text)
   spoken+=1
print('PLAYER CONTENT PASS: approved bedroom delta, '+str(len(notes['diary']))+' exact diary paragraphs, source hashes and '+str(spoken)+' spoken lines checked.')

# 2026-11-24 explicit removal of redundant study exit narration.
study=read('data/opening_study.json')
expected=json.loads(json.dumps(study))
for node in expected['nodes']:
 node['lines']=[line for line in node['lines'] if line['id']!='study_192']
 for line in node['lines']:
  if line['id']=='study_192_reply':line['actions']=[{'at':line['text'],'event':'leave_study'},{'at':line['text'],'event':'close_study'}]
visit=read('data/play/study_visit.json')
assert visit['nodes']==expected['nodes']
assert '2026-11-24' in visit['runtime_authority']
print('STAGING CONTENT PASS: one authorized narration removal; original study dialogue and exit actions retained.')

# Preserve the remaining literal excerpts around the 2026-12-04 adaptation.
for block,index in [("class_refusal",0),("class_intervention",3)]:
 assert content["blocks"][block][index][1] in novel,(block,index)
assert content["blocks"]["observation_8"][1][1]=="伊莎贝尔被衣服缠住了。"
assert content["blocks"]["lesson_end"][1][1]=="伊莎贝尔又看了一眼房门。西比拉这回没有催她，只将教典翻到头一页。"
print("NARRATIVE SOURCE PASS: literal excerpts and the explicit classroom transition checked.")

lunch=read('data/play/lunch.json')
third_chapter=(P/'../..'/lunch['source']).read_text('utf-8')
lunch_adaptations={
 'lunch_hall': {'西比拉小姐！您终于下来了。'},
 'lunch_meal': {'我吃面包就好。燕麦粥给你。', '……谢谢您。'},
}
for name,block in lunch['blocks'].items():
 for who,text in block:
  assert text in third_chapter or text in lunch_adaptations.get(name,()),(name,who,text)
print('LUNCH SOURCE PASS: dialogue checked against chapter three and the explicit adaptations.')
