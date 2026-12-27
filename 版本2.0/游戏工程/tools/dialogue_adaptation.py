"""Explicit, reviewable 2.0 narration edits; author's source stays immutable."""
from pathlib import Path
import json

MANIFEST = json.loads((Path(__file__).resolve().parents[1] / 'data/adaptations/dialogue_attribution_v1.json').read_text('utf-8'))
ALLOWED = {'opening_arrival': {103, 106}, 'opening_bedroom': {118, 134, 135, 141, 151, 157, 161, 164, 175}}
assert len(MANIFEST['entries']) == 11
for scene, indices in ALLOWED.items():
    assert {e['source_paragraph'] for e in MANIFEST['entries'] if e['scene'] == scene} == indices

def entries(scene):
    return [e for e in MANIFEST['entries'] if e['scene'] == scene]

def adapt(scene, paragraph, speaker, text):
    match = next((e for e in entries(scene) if e['source_paragraph'] == paragraph), None)
    if match is None:
        return text
    assert speaker == '旁白', 'Spoken dialogue is outside this adaptation'
    assert text == match['original'], 'Original changed; narration adaptation needs review'
    return match['text']

def read_seconds(text, adapted=False):
    return round(max(2.4, len(text) / 7 + 1.2) if adapted else max(5, len(text) / 7 + 1.5), 2)
