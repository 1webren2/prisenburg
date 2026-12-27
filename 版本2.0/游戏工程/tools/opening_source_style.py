from pathlib import Path
from copy import deepcopy
import json
P=Path(__file__).resolve().parents[1]
M=json.loads((P/'data/adaptations/opening_source_style_v2.json').read_text('utf-8'))
def lines(story):
 return story.get('lines') or [l for n in story['nodes'] for l in n['lines']]
def source_version(story):
 base=deepcopy(story);by_id={l['id']:l for l in lines(base)}
 for entry in M['entries']:
  if entry['scene']!=story['id']:continue
  cue=by_id[entry['id']]
  assert cue==entry['after'], 'Unapproved runtime change: '+entry['id']
  assert entry['before']['source_paragraph']==cue['source_paragraph']
  assert entry['before']['speaker']==cue['speaker']
  assert [a['event'] for a in cue.get('actions',[])]==[a['event'] for a in entry['before'].get('actions',[])]
  cue.clear();cue.update(deepcopy(entry['before']))
 return base
def apply(story):
 by_id={l['id']:l for l in lines(story)}
 for entry in M['entries']:
  if entry['scene']!=story['id']:continue
  cue=by_id[entry['id']]
  assert cue in [entry['before'],entry['after']], 'Source generation drift: '+entry['id']
  cue.clear();cue.update(deepcopy(entry['after']))
 return story
