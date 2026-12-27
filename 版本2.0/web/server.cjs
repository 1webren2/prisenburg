'use strict';
const http=require('node:http');
const fs=require('node:fs');
const path=require('node:path');
const crypto=require('node:crypto');
const {spawn}=require('node:child_process');
const ROOT=path.resolve(__dirname,'../..');
const VERSION=path.resolve(__dirname,'..');
const PORT=Number(process.env.PORTAL_PORT||8088);
const token=crypto.randomBytes(24).toString('hex');
const publicFiles=new Map(['index.html','style.css','app.js'].map(n=>['/'+(n==='index.html'?'':n),path.join(__dirname,'public',n)]));
const books=[['第一章','act1/source/第一幕原文.txt'],['第二章','act2/source/普里森堡第二章.txt'],['第三章','act3/source/第三章.txt'],...['第四','第五','第六','第七','第八','第九','第十','第十一'].map(n=>[n+'章','公用资源/文本资源/用户原文/小说原著/'+n+'章.txt'])].map(([title,file],i)=>({id:String(i+1),title,file:path.join(ROOT,file)}));
const portraits=[['sibylla','西比拉','常服','sibylla_cutout.png'],['aubrey','奥布里','府邸主人','aubrey_cutout.png'],['isabelle','伊莎贝尔','奥布里的妹妹','isabelle_cutout.png'],['haier','海尔','女仆','haier_cutout.png'],['brown','布朗','管家','brown_cutout.png']].map(([id,name,role,file])=>({id,name,role,file:path.join(VERSION,'游戏工程/assets/portraits/opening',file)}));
const assets=new Map(portraits.map(p=>[p.id,p.file]));
// One release manifest supplies both the visible progress and fixed launch routes.
const release=JSON.parse(fs.readFileSync(path.join(__dirname,'progress.json'),'utf8'));
function progress(){
  const segments=release.segments.map(({scene,story,...entry})=>{
    const data=JSON.parse(fs.readFileSync(path.join(VERSION,'游戏工程/data',story),'utf8'));
    const cues=data.lines||data.nodes.flatMap(node=>node.lines||[]);
    return {...entry,cues:cues.length};
  });
  return {...release,segments,totalCues:segments.reduce((sum,s)=>sum+s.cues,0)};
}
for(const key of ['courtyard','hall','corridor','study','bedroom','gate'])assets.set(key,path.join(__dirname,'public/media',key+'.png'));
const scenes=Object.fromEntries(release.segments.map(s=>[s.id,s.scene]));
scenes.corridor='res://scenes/opening_arrival.tscn';
scenes.play='res://scenes/player_chapter.tscn';
scenes.resume='res://scenes/player_chapter.tscn';
function launchArguments(key){
  if(!Object.hasOwn(scenes,key))throw Error('Unknown scene');
  const args=['--path',path.join(VERSION,'游戏工程'),'--log-file',path.join(VERSION,'游戏工程/artifacts/portal_game.log'),scenes[key]];
  if(key==='corridor')args.push('--','--arrival-corridor');
  if(key==='resume')args.push('--','--continue-play');
  return args;
}
let running=null;
function engine(){
  if(process.env.GODOT_EXE&&fs.existsSync(process.env.GODOT_EXE))return process.env.GODOT_EXE;
  const base=path.join(process.env.LOCALAPPDATA||'','Microsoft/WinGet/Packages');
  if(!fs.existsSync(base))return null;
  for(const entry of fs.readdirSync(base).filter(n=>n.startsWith('GodotEngine.GodotEngine_'))){
    const folder=path.join(base,entry);const file=fs.readdirSync(folder).find(n=>/^Godot.*_console\.exe$/.test(n));
    if(file)return path.join(folder,file);
  }
  return null;
}
function send(res,status,data,type='application/json; charset=utf-8'){
  res.writeHead(status,{'Content-Type':type,'Cache-Control':'no-store','X-Content-Type-Options':'nosniff','Referrer-Policy':'no-referrer','Content-Security-Policy':"default-src 'self'; img-src 'self'; style-src 'self'; script-src 'self'; object-src 'none'; frame-ancestors 'none'"});
  res.end(type.startsWith('application/json')?JSON.stringify(data):data);
}
function file(res,p){
  if(!fs.existsSync(p))return send(res,404,{error:'资料尚未找到'});
  const mime={'.png':'image/png','.html':'text/html; charset=utf-8','.css':'text/css; charset=utf-8','.js':'text/javascript; charset=utf-8'};
  send(res,200,fs.readFileSync(p),mime[path.extname(p)]||'application/octet-stream');
}
const server=http.createServer(async(req,res)=>{
  try{
    const host=req.headers.host||'';
    if(!['127.0.0.1:'+PORT,'localhost:'+PORT].includes(host))return send(res,403,{error:'仅允许本机访问'});
    const url=new URL(req.url,'http://'+host);
    if(req.method==='GET'&&url.pathname==='/api/health')return send(res,200,{app:'prisenburg-portal',ok:true,release:release.updated});
    if(req.method==='GET'&&url.pathname==='/api/catalog')return send(res,200,{token,books:books.map(({id,title,file})=>({id,title,available:fs.existsSync(file)})),portraits:portraits.map(({id,name,role})=>({id,name,role})),desktop:!!engine(),running:!!running,webAvailable:false,progress:progress()});
    if(req.method==='GET'&&url.pathname.startsWith('/api/book/')){
      const b=books.find(b=>b.id===url.pathname.slice('/api/book/'.length));
      if(!b||!fs.existsSync(b.file))return send(res,404,{error:'章节不存在'});
      return send(res,200,{id:b.id,title:b.title,text:fs.readFileSync(b.file,'utf8')});
    }
    if(req.method==='GET'&&url.pathname.startsWith('/media/')){
      const p=assets.get(url.pathname.slice(7));if(!p)return send(res,404,{error:'图片不存在'});return file(res,p);
    }
    if(req.method==='POST'&&url.pathname==='/api/launch'){
      if(req.headers.origin!=='http://'+host||req.headers['x-portal-token']!==token)return send(res,403,{error:'请从本机门户启动游戏'});
      let body='';for await(const chunk of req){body+=chunk;if(body.length>256)return send(res,413,{error:'请求过大'});}
      let key;try{key=JSON.parse(body)?.scene;}catch{return send(res,400,{error:'无效请求'});}
      if(!Object.hasOwn(scenes,key))return send(res,400,{error:'未知游戏入口'});
      if(running)return send(res,409,{error:'游戏已打开，请查看游戏窗口'});
      const executable=engine();if(!executable)return send(res,503,{error:'没有找到Godot桌面程序'});
      const project=path.join(VERSION,'游戏工程');const data=path.join(project,'artifacts/portal_appdata');fs.mkdirSync(data,{recursive:true});
      const args=launchArguments(key);
      const child=spawn(executable,args,{windowsHide:true,stdio:'ignore',env:{...process.env,APPDATA:data}});
      running=child;child.on('exit',()=>{if(running===child)running=null;});child.on('error',()=>{if(running===child)running=null;});
      await new Promise((resolve,reject)=>{child.once('spawn',resolve);child.once('error',reject);});
      return send(res,200,{ok:true,message:'游戏窗口正在打开。关闭游戏后可回到这里再次启动。'});
    }
    if(req.method==='GET'&&publicFiles.has(url.pathname))return file(res,publicFiles.get(url.pathname));
    return send(res,404,{error:'页面不存在'});
  }catch(err){console.error(err.message);send(res,500,{error:'读取失败，请检查本地文件'});}
});
if(require.main===module)server.listen(PORT,'127.0.0.1',()=>console.log('普里森堡门户 http://127.0.0.1:'+PORT));
module.exports={server,books,portraits,progress,launchArguments};
