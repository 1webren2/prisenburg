/**
 * 一把跑完所有检查
 * =====================================================================
 *   node 06_测试/run.cjs
 *
 * 六道：
 *   engine    —— 剧本站不站得住，所有分支是不是都能走通
 *   ui        —— 开始界面、立绘亮暗、背景、选项、存档（无头，不用开浏览器）
 *   server    —— 存档接口和静态文件（会真起一个服务器）
 *   fidelity  —— 每句话是不是都出自小说原文（不许自己编，也不许漏）
 *   daily     —— 日常层：时段菜单、日记记得对不对、HUD 接得上（无头）
 *   brew      —— 熬药：材料、药方、评分、账目与界面（无头）
 *
 * 单独的跑法： node 06_测试/engine.test.cjs
 */

const path = require('path');
const { spawnSync } = require('child_process');

const SUITES = [
  ['engine', '06_测试/engine.test.cjs', '剧本与引擎'],
  ['ui', '06_测试/ui.test.cjs', '渲染层（开始界面 / 立绘 / 背景 / 选项）'],
  ['server', '06_测试/server.test.cjs', '存档服务器'],
  ['fidelity', '06_测试/fidelity.cjs', '原文核对'],
  ['daily', '06_测试/daily.test.cjs', '日常层（时段 / 日记 / HUD）'],
  ['brew', '06_测试/brew.test.cjs', '熬药（材料 / 药方 / 引擎 / 账目 / 界面）'],
];

const ROOT = path.join(__dirname, '..');
const only = process.argv[2];
const results = [];

for (const [key, file, label] of SUITES) {
  if (only && key !== only) continue;
  console.log('\n' + '='.repeat(64));
  console.log(`▶ ${label}   (node ${file})`);
  console.log('='.repeat(64));

  const run = spawnSync(process.execPath, [file], { cwd: ROOT, stdio: 'inherit' });
  results.push({ key, label, ok: run.status === 0 });
}

if (!results.length) {
  console.error(`没有叫「${only}」的检查。可选：${SUITES.map((s) => s[0]).join(' / ')}`);
  process.exit(1);
}

console.log('\n' + '='.repeat(64));
for (const r of results) console.log(`${r.ok ? '✅' : '❌'} ${r.label}`);
const failed = results.filter((r) => !r.ok).length;
console.log(failed ? `\n❌ ${failed} 项没过` : '\n✅ 全部通过');
process.exit(failed ? 1 : 0);
