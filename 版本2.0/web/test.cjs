'use strict';
const assert=require('node:assert/strict');
const fs=require('node:fs');const path=require('node:path');
const {spawn}=require('node:child_process');
process.env.PORTAL_PORT='18088';
const {server,books,launchArguments}=require('./server.cjs');
const BASE='http://127.0.0.1:18088';let checks=0;
const check=(v,label)=>{assert.ok(v,label);console.log('PASS:',label);checks++;};
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
async function until(fn){for(let i=0;i<100;i++){try{const v=await fn();if(v)return v;}catch{}await sleep(100);}throw Error('Timed out');}
class CDP{
 constructor(ws){this.ws=ws;this.id=0;this.pending=new Map();ws.onmessage=e=>{const m=JSON.parse(e.data);if(m.id&&this.pending.has(m.id)){const p=this.pending.get(m.id);clearTimeout(p.timer);this.pending.delete(m.id);m.error?p.reject(Error(m.error.message)):p.resolve(m.result);}};}
 send(method,params={}){return new Promise((resolve,reject)=>{const id=++this.id;const timer=setTimeout(()=>{this.pending.delete(id);reject(Error(method+' timeout'));},10000);this.pending.set(id,{resolve,reject,timer});this.ws.send(JSON.stringify({id,method,params}));});}
 async eval(expression){const r=await this.send('Runtime.evaluate',{expression,returnByValue:true,awaitPromise:true});if(r.exceptionDetails)throw Error(JSON.stringify(r.exceptionDetails));return r.result.value;}
}
async function run(){
 await new Promise(r=>server.listen(18088,'127.0.0.1',r));
 let edge,cdp;
 try{
  const catalog=await(await fetch(BASE+'/api/catalog')).json();check(catalog.books.length===11&&catalog.books.every(b=>b.available),'all eleven original chapters available');
  check(catalog.progress.totalCues===152&&catalog.progress.segments.length===5,'current release counts all 152 actual cues across five segments');
  check(catalog.progress.boundary.includes('小熊玩偶')&&catalog.progress.boundary.includes('返回大厅'),'the catalog shows the playable lunch and its endpoint');
  for(const entry of catalog.progress.segments){
   const args=launchArguments(entry.id);check(args.includes('res://scenes/'+(entry.id==='opening'?'opening_carriage':'opening_'+entry.id)+'.tscn'),'fixed launch route '+entry.id);
  }
  check(launchArguments('play').includes('res://scenes/player_chapter.tscn')&&launchArguments('resume').includes('--continue-play'),'gameplay and resume routes point to the actual player chapter');
  check(launchArguments('corridor').includes('--arrival-corridor'),'corridor preserves the dedicated entry marker');
  for(const key of ['study','bedroom','courtyard','hall','corridor','gate']){const r=await fetch(BASE+'/media/'+key);check(r.ok&&r.headers.get('content-type')==='image/png','packaged screenshot '+key);}
  for(const book of books){const data=await(await fetch(BASE+'/api/book/'+book.id)).json();check(data.text===fs.readFileSync(book.file,'utf8'),book.title+' exact original text');}
  for(const p of catalog.portraits){const r=await fetch(BASE+'/media/'+p.id);check(r.ok&&r.headers.get('content-type')==='image/png',p.name+' original image served');}
  for(const p of ['/server.cjs','/api/book/../../server.cjs','/media/../../server.cjs','/save.json','/api/book/999'])check((await fetch(BASE+p)).status===404,'private/unknown path rejected '+p);
  check((await fetch(BASE+'/api/launch',{method:'POST',headers:{Origin:'https://foreign.invalid','Content-Type':'application/json'},body:'{"scene":"opening"}'})).status===403,'cross-origin game launch rejected');
  check((await fetch(BASE+'/api/launch',{method:'POST',headers:{Origin:BASE,'Content-Type':'application/json','X-Portal-Token':catalog.token},body:'{"scene":"../../bad"}'})).status===400,'only fixed scene identities accepted');
  const artifacts=path.join(__dirname,'artifacts');fs.mkdirSync(artifacts,{recursive:true});
  edge=spawn('C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',['--headless=new','--remote-debugging-port=9339','--user-data-dir='+path.join(artifacts,'edge-test-profile'),'--no-first-run','--no-default-browser-check',BASE],{windowsHide:true,stdio:'ignore'});
  const tab=await until(async()=>{const list=await(await fetch('http://127.0.0.1:9339/json')).json();return list.find(p=>p.type==='page'&&p.url.startsWith(BASE));});
  const ws=new WebSocket(tab.webSocketDebuggerUrl);await new Promise((r,j)=>{ws.onopen=r;ws.onerror=j;});cdp=new CDP(ws);
  await cdp.send('Emulation.setDeviceMetricsOverride',{width:1440,height:1000,deviceScaleFactor:1,mobile:false});
  await until(()=>cdp.eval('document.querySelectorAll(".portrait-card").length===5'));
  async function shot(name){await sleep(200);const r=await cdp.send('Page.captureScreenshot',{format:'png',captureBeyondViewport:false});fs.writeFileSync(path.join(artifacts,name+'.png'),Buffer.from(r.data,'base64'));}
  check(await cdp.eval('document.querySelector("#home").hidden===false'),'home visible');await shot('portal-home');
  await cdp.eval('document.querySelector(\'nav a[href="#novel"]\').click()');
  await until(()=>cdp.eval('document.querySelector("#book-text").textContent.length>100'));
  check(await cdp.eval('document.querySelectorAll(".chapter-link").length===11'),'browser chapter list');
  await cdp.eval('document.querySelectorAll(".chapter-link")[7].click()');
  await until(()=>cdp.eval('document.querySelector("#chapter-title").textContent==="第八章"'));
  check((await cdp.eval('document.querySelector("#book-text").textContent')).includes('。'),'reader displays chapter body');
  const oldSize=await cdp.eval('parseInt(getComputedStyle(document.querySelector("#book-text")).fontSize)');await cdp.eval('document.querySelector("#font-up").click()');check(await cdp.eval('parseInt(getComputedStyle(document.querySelector("#book-text")).fontSize)')===Math.min(26,oldSize+1),'reader font control');
  await cdp.eval('document.querySelector("#bookmark").click()');check(await cdp.eval('JSON.parse(localStorage.getItem("prisenburg.bookmarks"))["8"]>=0'),'reader bookmark stored');
  await shot('portal-reader');
  await cdp.eval('document.querySelector(\'nav a[href="#characters"]\').click()');await until(()=>cdp.eval('Array.from(document.querySelectorAll(".portrait-image img")).every(i=>i.complete&&i.naturalWidth>0)'));await shot('portal-gallery');
  await cdp.eval('document.querySelectorAll(".portrait-card")[2].click()');check(await cdp.eval('document.querySelector("dialog").open&&document.querySelector("#portrait-name").textContent==="伊莎贝尔"'),'portrait detail opens');await cdp.eval('document.querySelector("#close-dialog").click()');
  await cdp.eval('document.querySelector(\'nav a[href="#game"]\').click()');check(await cdp.eval('document.querySelector("#game").textContent.includes("浏览器内游玩尚未接入")'),'desktop versus browser version labeled truthfully');await until(()=>cdp.eval('document.querySelectorAll("#segment-entries .launch").length===7'));
  check(await cdp.eval('document.querySelector("#release-date").textContent.includes("152")&&document.querySelector("#progress-boundary").textContent.includes("尚未制作")'),'browser shows current progress and truthful endpoint');
  check(await cdp.eval('document.querySelectorAll("#game .launch").length===8'),'full play, gameplay, resume and five reference entries rendered');
  await cdp.eval(`window.portalLaunches=[];window.originalPortalFetch=window.fetch;window.fetch=(url,options)=>{if(url==='/api/launch'){portalLaunches.push({scene:JSON.parse(options.body).scene,token:options.headers['X-Portal-Token']});return Promise.resolve(new Response(JSON.stringify({ok:true,message:'启动请求验证'}),{headers:{'Content-Type':'application/json'}}));}return originalPortalFetch(url,options);};`);
  for(const id of ['opening','gate','arrival','bedroom','study','play','resume']){
   await cdp.eval(`document.querySelector('#segment-entries [data-scene="${id}"]').click()`);
   await until(()=>cdp.eval(`portalLaunches.some(p=>p.scene==='${id}')&&!document.querySelector('#segment-entries [data-scene="${id}"]').disabled`));
  }
  check(await cdp.eval('portalLaunches.length===7&&portalLaunches.every(p=>p.token.length===48)'),'all seven browser entries send a fixed scene identity and session token');
  await cdp.eval('window.fetch=window.originalPortalFetch;document.querySelector("#launch-status").textContent=""');
  await shot('portal-game');
  await cdp.send('Emulation.setDeviceMetricsOverride',{width:390,height:844,deviceScaleFactor:1,mobile:true});await cdp.eval('location.hash="#home"');await sleep(250);check(await cdp.eval('document.documentElement.scrollWidth<=innerWidth'),'mobile no horizontal overflow');check(await cdp.eval('document.querySelector("header").getBoundingClientRect().top>=0'),'mobile navigation stays visible after route change');await shot('portal-mobile');
  await cdp.eval('location.hash="#game"');await sleep(250);
  check(await cdp.eval('document.documentElement.scrollWidth<=innerWidth'),'game progress and screenshots fit mobile width');await shot('portal-game-mobile');
  console.log('PORTAL RESULT:',checks,'checks, 0 failures');
 }finally{if(cdp){try{await cdp.send('Browser.close');}catch{}cdp.ws.close();}else if(edge)edge.kill();await new Promise(r=>server.close(r));}
}
run().catch(err=>{console.error(err);process.exitCode=1;});
