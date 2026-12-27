'use strict';
const $=s=>document.querySelector(s);
let catalog,chapter=localStorage.getItem('prisenburg.chapter')||'1',loadVersion=0;
const safeGet=(key,fallback)=>{try{return JSON.parse(localStorage.getItem(key))??fallback;}catch{return fallback;}};
let size=Math.max(14,Math.min(26,safeGet('prisenburg.font',18)));
$('#book-text').style.setProperty('--reader-size',size+'px');
async function api(url,options){const response=await fetch(url,options);const data=await response.json();if(!response.ok)throw Error(data.error||'读取失败');return data;}
function route(){const name=['home','game','novel','characters'].includes(location.hash.slice(1))?location.hash.slice(1):'home';for(const section of document.querySelectorAll('.view'))section.hidden=section.id!==name;for(const link of document.querySelectorAll('nav a'))link.setAttribute('aria-current',link.hash==='#'+name?'page':'false');if(name==='novel'&&catalog)loadBook(chapter);window.scrollTo(0,0);if(name!=='novel')requestAnimationFrame(()=>window.scrollTo(0,0));}
function renderChapters(){const query=$('#book-search').value;$('#chapters').replaceChildren();for(const book of catalog.books.filter(b=>b.title.includes(query))){const button=document.createElement('button');button.className='chapter-link'+(book.id===chapter?' active':'');button.textContent=book.title;button.disabled=!book.available;button.onclick=()=>loadBook(book.id);$('#chapters').append(button);}}
async function loadBook(id){
 const version=++loadVersion;chapter=catalog.books.some(b=>b.id===id&&b.available)?id:catalog.books.find(b=>b.available)?.id;
 if(!chapter){$('#book-text').textContent='尚未找到小说原文。';return;}
 try{const book=await api('/api/book/'+chapter);if(version!==loadVersion)return;$('#chapter-title').textContent=book.title;$('#book-text').replaceChildren();for(const line of book.text.replace(/^\uFEFF/,'').split(/\r?\n/)){if(!line.trim())continue;const p=document.createElement('p');p.textContent=line;$('#book-text').append(p);}localStorage.setItem('prisenburg.chapter',chapter);renderChapters();$('#previous').disabled=Number(chapter)<=1;$('#next').disabled=Number(chapter)>=catalog.books.length;const saved=safeGet('prisenburg.bookmarks',{})[chapter];if(saved)requestAnimationFrame(()=>window.scrollTo(0,saved));}catch(err){$('#book-text').textContent=err.message;}
}
function gallery(){for(const person of catalog.portraits){const button=document.createElement('button');button.className='portrait-card';const wrap=document.createElement('div');wrap.className='portrait-image';const img=document.createElement('img');img.src='/media/'+person.id;img.alt=person.name+'立绘';img.loading='lazy';wrap.append(img);const text=document.createElement('div');text.className='portrait-caption';const name=document.createElement('h2');name.textContent=person.name;const role=document.createElement('p');role.textContent=person.role;text.append(name,role);button.append(wrap,text);button.onclick=()=>{$('#large-portrait').src=img.src;$('#large-portrait').alt=img.alt;$('#portrait-name').textContent=person.name;$('#portrait-dialog').showModal();};$('#portrait-grid').append(button);}}
function renderProgress(data){
 const p=data.progress;
 $('#progress-summary').textContent=p.playRoute||p.segments.map(s=>s.title).join(' → ');
 $('#progress-boundary').textContent=p.boundary;
 $('#release-date').textContent='更新于 '+p.updated+' · '+p.segments.length+'个连续片段 · '+p.totalCues+'条开场文本参考';
 $('#home-progress-detail').textContent='自主行动至次日晨课 · 最新整合 '+p.updated;
 for(const segment of p.segments){
   const item=document.createElement('li');item.textContent=segment.title;$('#story-route').append(item);
   const card=document.createElement('div');card.className='segment-card';
   const h=document.createElement('h3');h.textContent=segment.title;
   const description=document.createElement('p');description.textContent=segment.description;
   const button=document.createElement('button');button.className='button quiet launch';button.dataset.scene=segment.id;button.textContent='进入'+segment.title;button.disabled=!data.desktop;
   card.append(h,description,button);$('#segment-entries').append(card);
 }
 for(const entry of [{id:'play',title:'从卧室开始自主行动'},{id:'resume',title:'继续上次进度'}]){const b=document.createElement('button');b.className='button quiet launch';b.dataset.scene=entry.id;b.textContent=entry.title;b.disabled=!data.desktop;$('#segment-entries').prepend(b);}
 for(const change of p.changes){const item=document.createElement('li');item.textContent=change;$('#release-changes').append(item);}
}
document.addEventListener('click',async event=>{
 const button=event.target.closest('.launch');if(!button||button.disabled||!catalog)return;
 const buttons=[...document.querySelectorAll('.launch')];buttons.forEach(b=>b.disabled=true);
 try{const result=await api('/api/launch',{method:'POST',headers:{'Content-Type':'application/json','X-Portal-Token':catalog.token},body:JSON.stringify({scene:button.dataset.scene})});$('#launch-status').textContent=result.message;}
 catch(err){$('#launch-status').textContent=err.message;}
 finally{buttons.forEach(b=>b.disabled=!catalog.desktop);}
});
$('#close-dialog').onclick=()=>$('#portrait-dialog').close();$('#portrait-dialog').onclick=e=>{if(e.target===$('#portrait-dialog'))$('#portrait-dialog').close();};
$('#book-search').oninput=()=>renderChapters();$('#previous').onclick=()=>{window.scrollTo(0,0);loadBook(String(Number(chapter)-1));};$('#next').onclick=()=>{window.scrollTo(0,0);loadBook(String(Number(chapter)+1));};
for(const [id,delta]of [['font-down',-1],['font-up',1]])$('#'+id).onclick=()=>{size=Math.max(14,Math.min(26,size+delta));localStorage.setItem('prisenburg.font',JSON.stringify(size));$('#book-text').style.setProperty('--reader-size',size+'px');};
function savePosition(){if(location.hash!=='#novel')return;const bookmarks=safeGet('prisenburg.bookmarks',{});bookmarks[chapter]=window.scrollY;localStorage.setItem('prisenburg.bookmarks',JSON.stringify(bookmarks));}
$('#bookmark').onclick=()=>{savePosition();$('#bookmark').textContent='已记住';setTimeout(()=>$('#bookmark').textContent='记住此处',1200);};window.addEventListener('pagehide',savePosition);window.addEventListener('hashchange',route);let timer;window.addEventListener('scroll',()=>{clearTimeout(timer);timer=setTimeout(savePosition,300);});
route();api('/api/catalog').then(data=>{catalog=data;gallery();renderChapters();renderProgress(data);for(const button of document.querySelectorAll('.launch'))button.disabled=!data.desktop;if(!data.desktop)$('#launch-status').textContent='没有找到本机Godot程序，小说和图库仍可使用。';if(location.hash==='#novel')loadBook(chapter);}).catch(err=>{$('#launch-status').textContent=err.message;$('#book-text').textContent=err.message;});
