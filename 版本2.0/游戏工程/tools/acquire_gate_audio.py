"""Download selected public CC0 source packs; no login or paid content."""
from pathlib import Path
import concurrent.futures
import hashlib
import json
import re
import urllib.request
import zipfile

project = Path(__file__).resolve().parents[1]
destination = project.parent/'音频源文件'/'门前环境_20261110'
destination.mkdir(parents=True, exist_ok=True)

def get(url):
    request = urllib.request.Request(url, headers={'User-Agent':'Mozilla/5.0', 'Referer':'https://kenney.nl/'})
    with urllib.request.urlopen(request, timeout=30) as response:
        return response.read()

def acquire(spec):
    name,author,page,download = spec
    if page.startswith('https://kenney.nl/'):
        html=get(page)
        (destination/(name+'.html')).write_bytes(html)
        identifier=re.search(rb"data-download-id='([^']+)'",html).group(1).decode()
        download='https://kenney.nl/download-link/'+identifier
        signed=json.loads(get(download))['url']
        content=get(signed)
    else:
        (destination/(name+'.html')).write_bytes(get(page))
        content=get(download)
    filename=name+('.zip' if content[:2]==b'PK' else '.ogg')
    target=destination/filename
    if target.exists() and target.read_bytes()!=content:
        raise RuntimeError('Refusing to overwrite changed source '+filename)
    target.write_bytes(content)
    record=dict(file=filename,author=author,source=page,download=download,
                license='CC0',license_url='https://creativecommons.org/publicdomain/zero/1.0/',
                sha256=hashlib.sha256(content).hexdigest(),bytes=len(content),checked='2026-11-10')
    if filename.endswith('.zip'):
        with zipfile.ZipFile(target) as z:
            names=z.namelist()
        print(name, len(names), 'entries:', names[:12])
    else: print(name,len(content),'bytes')
    return record

specs=[('kenney_impact','Kenney','https://kenney.nl/assets/impact-sounds',None),
       ('kenney_rpg','Kenney','https://kenney.nl/assets/rpg-audio',None),
       ('bart_winch','bart','https://opengameart.org/content/chain-winch-sounds','https://opengameart.org/sites/default/files/winch.zip'),
       ('fabric_rustling','Iochi Glaucus','https://opengameart.org/content/fabric-rustling','https://opengameart.org/sites/default/files/rustling.ogg'),
       ('tinyworlds_steps','TinyWorlds','https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud','https://opengameart.org/sites/default/files/%5Bkdd%5DDifferentSteps_0.zip')]
records=[]
with concurrent.futures.ThreadPoolExecutor(max_workers=4) as executor:
    for spec,future in zip(specs,[executor.submit(acquire,spec) for spec in specs]):
        try: records.append(future.result())
        except Exception as error: print('UNAVAILABLE:',spec[0],type(error).__name__,str(error))
(destination/'sources.json').write_text(json.dumps(records,ensure_ascii=False,indent=2)+'\n','utf-8')
