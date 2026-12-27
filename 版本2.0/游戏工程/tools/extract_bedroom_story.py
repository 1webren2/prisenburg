"""Extract the next confirmed author scene without modifying its source."""
from pathlib import Path
import hashlib
import json
import zipfile
import xml.etree.ElementTree as ET
from dialogue_adaptation import adapt, entries, read_seconds

PROJECT = Path(__file__).resolve().parents[1]
BASE = json.loads((PROJECT / 'data/opening_arrival.json').read_text('utf-8'))
SOURCE = PROJECT.parents[1] / BASE['source']
assert hashlib.sha256(SOURCE.read_bytes()).hexdigest() == BASE['source_sha256']
with zipfile.ZipFile(SOURCE) as archive:
    root = ET.fromstring(archive.read('word/document.xml'))
ns = {'w': 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'}
paragraphs = [''.join(t.text or '' for t in p.findall('.//w:t', ns)) for p in root.findall('.//w:p', ns)]
# The user's revision removes response menus. Use the causally complete
# farewell/interruption route, then ask the two room questions in sequence.
actions = {
    113: [('西比拉站起身', 'stand_up'), ('将行李放在床上', 'put_luggage'), ('手指摸着崭新的木柜', 'inspect_cabinet')],
    115: [('送来的衣服', 'hear_haier')],
    117: [('一条不大不小的缝', 'crack_door')],
    118: [('接过衣服', 'take_clothes')],
    121: [('眼睛四处乱瞟着', 'haier_hesitates')],
    134: [('准备将门关上', 'close_door')],
    135: [('抵住了门', 'hold_door')],
    140: [('重新将门打开', 'open_inside'), ('指着床边', 'indicate_bed'), ('放在了书桌之上', 'put_clothes')],
    141: [('走进房间', 'haier_enters')],
    150: [('在床沿坐下', 'sit_together')],
    161: [('随意地晃着', 'haier_feet')],
    172: [('跳下床', 'haier_stands'), ('看向西比拉', 'haier_turns')],
    175: [('将海尔送出房间', 'escort_out')],
    177: [('弯腰感谢', 'haier_bows')],
    181: [('将房门轻轻关上', 'close_farewell')],
}
specs = [('b1_room', [112, 113]), ('b2_haier_knock', list(range(115, 124))),
         ('b3_letgo', list(range(133, 137))), ('b4_enter', list(range(139, 143))),
         ('b5_quarters', list(range(149, 155))), ('b5_no_servant', [156, 157]),
         ('b6_laundry', list(range(160, 165))), ('b7_offer', list(range(166, 171))),
         ('b8_farewell', list(range(172, 182)))]
original = paragraphs[154].split('：', 1)[1]
corrected = '二楼是厨师长、糕点师、大人的药师和管家先生住的地方，而三楼是大人以及伊莎贝尔小姐居住的地方，现在又加上了西比拉小姐。'
nodes = []
for number, (node_id, indices) in enumerate(specs):
    lines = []
    for index in indices:
        speaker, text = paragraphs[index].split('：', 1)
        adapted = adapt('opening_bedroom', index, speaker, text)
        if adapted is None:
            continue
        if index == 154:
            adapted = corrected
        line = dict(id=f'bedroom_{index}', speaker=speaker, text=adapted,
                    kind='narration' if speaker == '旁白' else 'dialogue',
                    source_paragraph=index, read_seconds=read_seconds(adapted, index != 154 and adapted != text))
        if index in actions:
            line['actions'] = [dict(at=marker, event=event) for marker, event in actions[index]]
        lines.append(line)
    node = dict(id=node_id, title='第一天 · 新房间' if number < 4 else '第一夜 · 与海尔交谈', lines=lines)
    if number + 1 < len(specs):
        node['next'] = specs[number + 1][0]
    else:
        node['ending'] = '第一夜 · 书房的吩咐'
    nodes.append(node)
data = dict(id='opening_bedroom', text_status='author_script_with_explicit_floor_revision', source=BASE['source'],
            source_sha256=BASE['source_sha256'], entry='b1_room', nodes=nodes,
            scope='Linear author scene112-181, no response menus. Questions about quarters and personal servants are sequential.',
            continuity=dict(floor=3, adjacent_room='伊莎贝尔', brown_residence_floor=2),
            adaptations=[dict(source_paragraph=154, original=original, text=corrected,
                              authority='用户本轮明确确认布朗住二楼，并要求修改原先将其安排在三楼的台词。')])
data['narration_adaptations'] = entries('opening_bedroom')
data['text_status'] = 'author_script_with_authorized_narration_and_floor_adaptation'
print('EXTRACTED', sum(len(n['lines']) for n in nodes), 'linear bedroom source cues; applying approved runtime adaptation')

# Apply the latest authorized 2.0 runtime layer after source extraction.
from opening_source_style import apply
apply(data)
(PROJECT / "data" / (data["id"]+".json")).write_text(json.dumps(data,ensure_ascii=False,indent=2)+"\n", "utf-8")
