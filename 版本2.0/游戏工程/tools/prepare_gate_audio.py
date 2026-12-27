"""Select CC0 audio from preserved source archives, convert one float WAV."""
from pathlib import Path
import hashlib,json,struct,wave,zipfile
import numpy as np

project=Path(__file__).resolve().parents[1]
source=project.parent/'音频源文件'/'门前环境_20261110'
destination=project/'assets/audio/gate'
destination.mkdir(parents=True,exist_ok=True)
source_records={entry['file']:entry for entry in json.loads((source/'sources.json').read_text('utf-8'))}
choices=[('tinyworlds_steps.zip','mud02.ogg','foot_mud.ogg','mud footsteps'),
         ('tinyworlds_steps.zip','stone01.ogg','foot_stone.ogg','stone gate passage footsteps'),
         *[('tinyworlds_steps.zip',f'wood0{i}.ogg',f'foot_wood_{i}.ogg','wooden bridge footsteps') for i in range(1,4)],
         ('kenney_rpg.zip','Audio/cloth1.ogg','cloth_1.ogg','handkerchief handling'),
         ('kenney_rpg.zip','Audio/cloth2.ogg','cloth_2.ogg','umbrella fabric movement'),
         ('kenney_rpg.zip','Audio/creak1.ogg','carriage_creak.ogg','short wooden carriage creak'),
         ('kenney_impact.zip','Audio/impactWood_heavy_000.ogg','bridge_land.ogg','wooden bridge landing'),
         ('bart_winch.zip','winch - Marker #8.wav','chain_lower.wav','chain winch movement')]
records=[]
for archive,member,name,role in choices:
    record=source_records[archive]
    assert hashlib.sha256((source/archive).read_bytes()).hexdigest()==record['sha256']
    with zipfile.ZipFile(source/archive) as z: content=z.read(member)
    processing='Source bytes unchanged'
    if name=='chain_lower.wav':
        at=12;fmt=None;data=None
        while at+8<=len(content):
            tag=content[at:at+4];size=struct.unpack_from('<I',content,at+4)[0]
            block=content[at+8:at+8+size]
            if tag==b'fmt ': fmt=struct.unpack_from('<HHIIHH',block)
            if tag==b'data': data=block
            at+=8+size+(size%2)
        assert fmt[0]==3 and fmt[-1]==32
        channels,rate=fmt[1],fmt[2]
        samples=np.frombuffer(data,dtype='<f4').reshape(-1,channels).mean(axis=1)
        samples=samples[:round(rate*2.8)].copy()
        samples*=0.75/max(0.001,float(np.max(np.abs(samples))))
        fade=round(rate*0.015)
        samples[:fade]*=np.linspace(0,1,fade);samples[-fade:]*=np.linspace(1,0,fade)
        with wave.open(str(destination/name),'wb') as output:
            output.setnchannels(1);output.setsampwidth(2);output.setframerate(rate)
            output.writeframes(np.round(samples*32767).astype('<i2').tobytes())
        content=(destination/name).read_bytes()
        processing='First 2.8s; stereo float32 to mono PCM16; peak0.75; 15ms edge fades. Author describes source as synthesized winch foley, not a field recording.'
    else: (destination/name).write_bytes(content)
    records.append(dict(file=name,author=record['author'],source=record['source'],archive=archive,member=member,
                        archive_sha256=record['sha256'],sha256=hashlib.sha256(content).hexdigest(),bytes=len(content),
                        license='CC0',license_url=record['license_url'],role=role,processing=processing))
(destination/'sources.json').write_text(json.dumps(records,ensure_ascii=False,indent=2)+'\n','utf-8')
print('PREPARED:',len(records),'runtime sounds; original archives retained')
