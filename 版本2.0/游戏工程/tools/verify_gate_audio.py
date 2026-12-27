"""Verify local audio bytes against preserved original source archives."""
from pathlib import Path
import hashlib,json,zipfile
project=Path(__file__).resolve().parents[1]
originals=project.parent/'音频源文件'/'门前环境_20261110'
folder=project/'assets/audio/gate'
records=json.loads((folder/'sources.json').read_text('utf-8'))
for entry in records:
    data=(folder/entry['file']).read_bytes()
    assert hashlib.sha256(data).hexdigest()==entry['sha256']
    assert len(data)==entry['bytes'] and entry['license']=='CC0'
    archive=(originals/entry['archive']).read_bytes()
    assert hashlib.sha256(archive).hexdigest()==entry['archive_sha256']
    if entry['processing']=='Source bytes unchanged':
        with zipfile.ZipFile(originals/entry['archive']) as z: assert z.read(entry['member'])==data
print(f'GATE AUDIO PASS: {len(records)} CC0 sounds; runtime bytes, sources and archive hashes verified')
