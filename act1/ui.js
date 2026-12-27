/**
 * 第一幕 · 网页渲染层
 * =====================================================================
 * 这一层只做一件事：把 StoryEngine 的事件画成 DOM，不碰任何剧情逻辑。
 * 剧情规则全在 engine.js 里（那份代码不依赖 DOM，Node 里跑得动、测得了），
 * 这里换成 Canvas、或者换成别的排版，都不用动引擎。
 * 引擎在浏览器里挂在 window.Act1Story 上（见 engine.js 末尾的 UMD 包装）。
 *
 * 结构：
 *   .bg-layer       背景：像素块网格 + 真实图片层（图片在就盖住网格）
 *   .portrait-slot  立绘，左右两个槽位，每个都是同样的两层
 *   .dialogue-box   底部半透明对话框（出选项 / 到结局时收起来）
 *   .choices        选项按钮
 *   .stats-panel    隐藏数值面板（按 V 切换）
 *
 * ---------------------------------------------------------------
 * 【立绘怎么摆】
 *   左槽 = 主视角角色此刻的样子   —— 节点的 art.portrait
 *   右槽 = 正在说话的那一位       —— characters[speaker].portrait
 *   主视角角色自己开口时右槽留空，左槽由压暗变亮。
 *   换装不需要额外机制：给换衣服的那个节点写一个不同的 art.portrait 就行。
 *
 * 【替换真实图片】
 *   素材在 story.json 的 art.assets 里写 "src": "../images/我的图.webp"。
 *   没写 src 就按约定找 images/<素材key>.webp（见 CONFIG.imageDir / imageExt）。
 *   图片放上去就自动生效，不需要改代码：图片层盖在像素块网格上面，
 *   404 的时候浏览器不画任何东西，底下的像素块就露出来了（占位）。
 * ---------------------------------------------------------------
 */

(function (root, factory) {
  const api = factory();

  if (typeof module === 'object' && module.exports) {
    module.exports = api;
  } else {
    root.Act1UI = api;
    api.boot();          // 浏览器里自动接管当前页面
  }
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  /* ===================================================================
   * 0. 配置
   * =================================================================== */

  const CONFIG = {
    /**
     * 没写 src 的素材按约定来这里找图：根目录的 images/<素材key>.webp。
     * 页面在 /act1/ 下，所以要 `..` 上一级才到仓库根目录。
     */
    imageDir: '../images/',
    /** 素材没写 src 时的兜底扩展名 —— 插画都转成 WebP 了，新素材也照这个来 */
    imageExt: '.webp',
    /** 打字机速度（毫秒/字）。系统设了「减少动画」会自动跳过 */
    typeSpeed: 24,
    /** 一次最多提前拉几张图（背景 + 立绘 + 说话人的脸都算在内） */
    prefetchLimit: 6,
    /** 图片加载超过这么久才冒「加载中…」—— 图来得快的时候不该闪一下 */
    loadingHintDelay: 160,
    /**
     * 存档写在浏览器自己的 localStorage 里的哪把钥匙底下。
     * 网页是纯静态的（部署在 Vercel 上，没有后端可调），存档只活在玩家这台机器上。
     */
    storageKey: 'prisenburg.act1.save',

    /* ---------- 立绘 ---------- */

    /**
     * 立绘一律用 story.json 里指定的那张（characters[].portrait /
     * 节点的 art.portrait）。这里是 null —— 早先各角色的立绘还没画好时，
     * 这里曾经写死成 'chr_sibylla' 让大家借西比拉的脸，现在都画好了。
     */
    portraitOverride: null,
    /** 节点没写 art.portrait 时兜底用哪张 —— 保证左槽不空场 */
    fallbackPortrait: 'chr_sibylla',

    /* ---------- 开始界面 ---------- */

    /** 开始界面用哪个素材当背景（马车图） */
    titleBackground: 'bg_carriage',
  };

  /** 某个素材该去哪个路径找真实图片 */
  function imageSrc(key, asset) {
    if (asset && asset.src) return asset.src;        // story.json 里显式指定的优先
    return CONFIG.imageDir + key + CONFIG.imageExt;
  }

  /**
   * 把 rel 拼到 base（一个文件路径）所在目录后面，处理 . 和 ..。
   * 用来顺着 meta.continues 找后面几幕的剧本。
   *
   * 返回的是**相对当前页面**的路径（fetch 会拿页面地址去解），不是绝对路径。
   * 入口剧本现在在 03_游戏运行文本 里，已经不和页面同目录；把 base 当成页面相对
   * 路径来拼仍然成立：比如入口是 '../03_.../act1.json'，它写 '../00_.../act2.json'，
   * 拼出来就是 '../03_.../00_.../act2.json'，浏览器从 /act1/ 退一级正好找到。
   *
   * 注意开头的 .. 要留着：base 是 'story.json'（stage0 的老约定）时它没有目录部分，
   * 而 '../act2/story.json' 正是靠这个 .. 从 /act1/ 上到根再进 /act2/ 的。
   * 这里如果把栈底的 .. 弹掉（早先就是这么写的），路径会悄悄变成
   * 'act2/story.json'，浏览器就去 /act1/act2/ 找 —— 第二幕整个载入不了。
   */
  function resolvePath(rel, base) {
    if (/^[a-z][a-z0-9+.-]*:|^\//i.test(rel)) return rel;    // 绝对地址 / 绝对路径，原样用
    const dir = base.slice(0, base.lastIndexOf('/') + 1);    // '' 或 'a/b/'
    const stack = [];
    for (const p of (dir + rel).split('/')) {
      if (p === '' || p === '.') continue;
      if (p === '..') {
        if (stack.length && stack[stack.length - 1] !== '..') stack.pop();
        else stack.push('..');                              // 没得弹了就把 .. 留着
      } else stack.push(p);
    }
    return stack.join('/');
  }

  /* ===================================================================
   * 1. 小工具
   * =================================================================== */

  function setChildren(el, node) {
    while (el.firstChild) el.removeChild(el.firstChild);
    if (node) el.appendChild(node);
  }

  function el(doc, tag, className, text) {
    const node = doc.createElement(tag);
    if (className) node.className = className;
    if (text !== undefined) node.textContent = text;
    return node;
  }

  function prefersReducedMotion(win) {
    try {
      return !!(win && win.matchMedia && win.matchMedia('(prefers-reduced-motion: reduce)').matches);
    } catch (err) { return false; }
  }

  /**
   * 取 localStorage。**必须包在 try 里**：站点数据被禁、被嵌在 iframe 里、
   * 某些浏览器的无痕模式下，光是读这个属性就会抛 SecurityError，
   * 不接住的话整个页面会白屏 —— 存档只是个小功能，不该拖垮整场戏。
   *
   * 参数是注入进来的 window（测试里是替身），所以替身挂上 localStorage 就能测。
   */
  function localStore(win) {
    try {
      if (win && win.localStorage) return win.localStorage;
    } catch (err) { /* 落下去试全局那个 */ }
    try {
      return typeof localStorage !== 'undefined' ? localStorage : null;
    } catch (err) { return null; }
  }

  /* ===================================================================
   * 2. 像素块网格
   * =================================================================== */

  /**
   * 把一个素材画成 CSS Grid 的格子。每个格子一个 <i>，
   * 背景色来自引擎生成的矩阵；null 的格子留空（透明）。
   */
  function buildPixelGrid(engine, key, doc) {
    const art = engine.pixelArt(key);
    if (!art) return null;

    const grid = el(doc, 'div', 'pixel-grid pixel-grid--' + (art.kind === 'portrait' ? 'portrait' : 'bg'));
    grid.setAttribute('data-asset', key);
    grid.setAttribute('data-cols', String(art.cols));
    grid.setAttribute('data-rows', String(art.rows));
    // 用 1fr 让整块图自适应容器大小，格子本身不设死宽高
    grid.style.gridTemplateColumns = 'repeat(' + art.cols + ', 1fr)';
    grid.style.gridTemplateRows = 'repeat(' + art.rows + ', 1fr)';

    for (let y = 0; y < art.matrix.length; y++) {
      const row = art.matrix[y];
      for (let x = 0; x < row.length; x++) {
        const color = row[x];
        const cell = doc.createElement('i');
        if (color) {
          cell.style.background = color;
        } else {
          cell.className = 'empty';        // 留空：让底下的背景透出来
        }
        grid.appendChild(cell);
      }
    }
    return grid;
  }

  /* ===================================================================
   * 3. 渲染器
   * =================================================================== */

  class Act1UI {
    /**
     * @param {object} engine  StoryEngine 实例
     * @param {object} [options]
     * @param {object} [options.doc]   document（测试时可注入替身）
     * @param {object} [options.win]   window（拿 matchMedia / fetch / setTimeout）
     * @param {object} [options.hooks] { onState } 状态变化回调，方便外部扩展
     */
    constructor(engine, options) {
      const opts = options || {};
      this.engine = engine;
      this.doc = opts.doc || (typeof document !== 'undefined' ? document : null);
      this.win = opts.win || (typeof window !== 'undefined' ? window : null);
      this.hooks = opts.hooks || {};
      if (!this.doc) throw new Error('Act1UI 需要一个 document（可以注入替身）');

      this.reducedMotion = prefersReducedMotion(this.win);
      this.els = {};
      this.keyIndex = -1;          // ↑↓ 选中的那一项（只影响画面，不碰引擎）
      this._bgKey = null;
      this._portraitKeys = { left: undefined, right: undefined };
      this._speaking = { left: false, right: false };
      this._typing = null;          // 打字机定时器
      this._pending = null;         // 打字中还没播完的那一行
      this.view = null;
      this.locked = false;          // 打字未完成时锁住推进
      this._loading = 0;            // 正在加载的图片张数，见 _beginLoad()
      this._loadingTimer = null;    // 「加载中…」的延迟器
      this._loadingEl = null;
      this._prefetched = null;      // 已经提前拉过的 url，不重复拉
      this._cut = null;             // 过场插画那一层的元素（运行时造，见 buildCutscene）
      this._cutOpen = false;        // 铺着的时候不放行推进
      this._cutShownNode = null;    // 已经演过插画的节点 id：一个节点只演一次
    }

    /* ---------------- 挂载 ---------------- */

    /** 抓取页面上的元素；页面里缺哪个就报哪个，方便定位 */
    mount() {
      const doc = this.doc;
      const need = [
        'bg-layer', 'bg-grid-host', 'bg-image',
        'portrait-layer', 'portrait-grid-host', 'portrait-image',
        'portrait-layer-r', 'portrait-grid-host-r', 'portrait-image-r',
        'pov-banner', 'title-bar', 'dialogue-box', 'speaker-plate',
        'dialogue-text', 'next-hint', 'choices', 'stats-panel', 'stats-body',
        'stats-toggle', 'save-btn', 'load-btn', 'server-dot', 'pause-btn',
        'sys-menu', 'sys-menu-veil', 'sys-continue', 'sys-keys', 'sys-keys-panel',
        'sys-title', 'sys-quit',
        'toast', 'end-screen', 'end-stats', 'end-title', 'end-sub', 'end-continue',
        'title-screen', 'title-bg', 'title-start',
        'end-roam',
        'outfit-screen', 'outfit-veil', 'outfit-portrait', 'outfit-grid-host',
        'outfit-image', 'outfit-line', 'outfit-choices',
      ];
      const missing = [];
      for (const id of need) {
        this.els[id] = doc.getElementById(id);
        if (!this.els[id]) missing.push(id);
      }
      if (missing.length) throw new Error('页面缺少这些元素：' + missing.join(', '));

      // 引擎事件 -> 渲染
      this.engine.on('pov', (info) => this.showPovBanner(info));
      this.engine.on('node', () => { this.showPovBanner(this.engine.povSwitchInfo); });

      this.bindInput();
      this.buildCutscene();
      return this;
    }

    /* ---------------- 背景 / 立绘 ---------------- */

    /**
     * 把真实图片铺到某一层上，并且等它**真加载出来了**再把底下的像素块收掉。
     *
     * 为什么必须收：立绘是透明背景的 PNG，像素占位那一层就在它下面，
     * 透明的地方会原样透出彩色方格 —— 看上去就是人物背后糊了一块马赛克，
     * 也就是「立绘和场景之间有边界感」。图片 404 时走 onerror，
     * 像素块照旧留着，占位功能不受影响。
     */
    applyImageLayer(imgEl, gridEl, key, asset) {
      gridEl.style.display = '';              // 先亮着：图没到之前总得有东西看

      if (!key) {
        imgEl.removeAttribute('data-src');
        imgEl.style.backgroundImage = 'none';
        return;
      }

      const url = imageSrc(key, asset);
      imgEl.setAttribute('data-src', url);
      imgEl.style.backgroundImage = 'url("' + url + '")';

      // 无头测试环境没有 Image，就保持像素块（那正是没有真图时的样子）
      const win = this.win;
      if (!win || typeof win.Image !== 'function') return;

      // 换图换得比加载还快时，回调回来要能认出「这已经不是当前那张了」
      const stillCurrent = () => imgEl.getAttribute('data-src') === url;
      const probe = new win.Image();
      this._beginLoad();
      probe.onload = () => {
        this._endLoad();
        if (stillCurrent()) gridEl.style.display = 'none';
      };
      probe.onerror = () => {
        this._endLoad();
        if (stillCurrent()) gridEl.style.display = '';
      };
      probe.src = url;
    }

    setBackground(key) {
      if (key === this._bgKey) return;         // 没变就别重建（几百个格子呢）
      this._bgKey = key;
      const asset = key ? this.engine.assets[key] : null;
      setChildren(this.els['bg-grid-host'], key ? buildPixelGrid(this.engine, key, this.doc) : null);
      this.applyImageLayer(this.els['bg-image'], this.els['bg-grid-host'], key, asset);
    }

    /** 立绘到底画哪一张：override（早先的临时统一）> 指定的 > 兜底 */
    resolvePortrait(key) {
      return CONFIG.portraitOverride || key || CONFIG.fallbackPortrait;
    }

    /** 左槽 / 右槽的三个元素 */
    slotEls(side) {
      return side === 'right'
        ? {
          slot: this.els['portrait-layer-r'],
          grid: this.els['portrait-grid-host-r'],
          img: this.els['portrait-image-r'],
        }
        : {
          slot: this.els['portrait-layer'],
          grid: this.els['portrait-grid-host'],
          img: this.els['portrait-image'],
        };
    }

    /**
     * 给某个槽位换图。side = 'left'（默认，主视角角色）| 'right'（说话人）
     *
     * key 传 null 表示这个槽位这一格没人：**整个槽位要藏起来**。
     * 不能只是不画图 —— applyImageLayer 在没有 key 的时候会把像素占位网格放出来，
     * 右槽没人时就会多出一块马赛克方块，等于把「边界感」搬到了右边。
     */
    setPortrait(key, side) {
      side = side === 'right' ? 'right' : 'left';
      key = key ? this.resolvePortrait(key) : null;
      const els = this.slotEls(side);

      els.slot.classList.toggle('empty', !key);
      if (key === this._portraitKeys[side]) return;
      this._portraitKeys[side] = key;

      els.grid.style.display = '';
      setChildren(els.grid, key ? buildPixelGrid(this.engine, key, this.doc) : null);
      this.applyImageLayer(els.img, els.grid, key, key ? this.engine.assets[key] : null);
    }

    /** 立绘的「亮着 / 后缩压暗」两态，样式在 style.css 的 .portrait-slot 那几条 */
    setSpeaking(side, on) {
      side = side === 'right' ? 'right' : 'left';
      on = !!on;
      if (on === this._speaking[side]) return;
      this._speaking[side] = on;
      this.slotEls(side).slot.classList.toggle('speaking', on);
    }

    /**
     * 两个槽位这一格各放谁 —— showLine / showChoices / 结局屏共用一份，
     * 免得三处逻辑各写一遍、日子久了走样。
     *
     *   左槽：主视角角色此刻的样子（节点 art.portrait，换装就是换它）
     *   右槽：正在说话的那一位；旁白不说话、主视角角色自己开口时右槽留空
     *   左槽亮不亮：主视角角色在说话，或者正在出选项（＝玩家替 TA 做决定）
     *
     * 「两槽是同一个人就把右槽收掉」必须按**角色身份**判，不能按素材 key 判 ——
     * 换装之后 chr_sibylla 和 chr_sibylla_teacher 是两个 key，
     * 按 key 比会让西比拉穿着两套衣服同时站在左右两边。
     */
    resolveSlots(view) {
      const e = this.engine;
      const art = (view && view.context) || e.currentArt();
      const left = art.portrait || null;

      const speaker = (view && view.type === 'line' && !view.narration) ? view.speaker : null;
      const povSpeaking = !!speaker && speaker === e.pov;
      const right = (speaker && !povSpeaking) ? (view.portrait || null) : null;

      if (view && view.type === 'choices') {
        // 房间里是「你来做客」：左槽是奥布里（他不说话），右槽是房间里那个人
        // 此刻的样子（＝她当前穿的那套），亮着。view.room 由引擎的状态机填。
        const room = view.room;
        if (room && room.portrait) {
          return { left, right: room.portrait, leftLit: false, rightLit: true };
        }
        return { left, right: null, leftLit: true, rightLit: false };
      }

      // 自由活动里站在房间里的时候，旁白不该把她从画面里抹掉 ——
      // 台词一句一句播，人一直站在那儿（不亮，但不下场）
      if (view && view.type === 'line' && view.roam) {
        const room = e._roamRoomView ? e._roamRoomView() : null;
        if (room && room.portrait && !povSpeaking) {
          const r = right || room.portrait;
          return { left, right: r, leftLit: false, rightLit: !!r };
        }
      }

      return { left, right, leftLit: povSpeaking, rightLit: !!right };
    }

    /**
     * 对话框的开/收。出选项、走到结局时收起来 —— 不再让上一句话以半透明状态
     * 赖在屏幕底部。样式挂在 #dialogue-box.collapsed 上（用 transform 收，
     * 不收 display，这样它仍然占着原来的高度，上面的选项不会往下跳）。
     */
    setDialogueOpen(on) {
      on = !!on;
      this.els['dialogue-box'].classList.toggle('collapsed', !on);
      if (!on) this.stopTyping();       // 收起时别留着打字机自己跑
    }

    /* ===================================================================
     * 预加载 + 「加载中…」提示
     * -------------------------------------------------------------------
     * 立绘是几百 KB 的图，等它到位要几百毫秒；玩家点了选项才去拉，那一眼
     * 就是空场。所以每画完一格，顺手把**下一格**要用的图在后台拉下来
     * （引擎的 upcomingAssets() 说拉哪几张，这里只管拉）。
     *
     * 拉的时候不白屏：底下那层像素占位网格一直亮着（就是那张「低像素图」），
     * 超过 CONFIG.loadingHintDelay 还没到位，再补一句「加载中…」——
     * 图来得快的时候不该闪一下。
     * =================================================================== */

    /** 提前把这几张素材拉进浏览器缓存 */
    prefetch(keys) {
      const win = this.win;
      // 无头环境没有 Image，直接跳过（和 applyImageLayer 里那道判断一个道理）
      if (!win || typeof win.Image !== 'function') return 0;
      if (!this._prefetched) this._prefetched = {};

      let started = 0;
      for (const key of keys || []) {
        const url = imageSrc(key, this.engine.assets[key]);
        if (this._prefetched[url]) continue;      // 拉过就别重复拉
        this._prefetched[url] = true;
        this._beginLoad();
        const img = new win.Image();
        img.onload = () => this._endLoad();
        img.onerror = () => this._endLoad();      // 失败也算完事，不能把计数器吊死
        img.src = url;
        started += 1;
      }
      return started;
    }

    /** 又一张图开始加载了 */
    _beginLoad() {
      this._loading += 1;
      if (this._loading === 1 && this.win && this.win.setTimeout) {
        this._loadingTimer = this.win.setTimeout(() => {
          this._loadingTimer = null;
          if (this._loading > 0) this.setLoadingHint(true);
        }, CONFIG.loadingHintDelay);
      }
    }

    /** 一张图完了（成功失败都算） */
    _endLoad() {
      this._loading = Math.max(0, this._loading - 1);
      if (this._loading > 0) return;
      if (this._loadingTimer && this.win && this.win.clearTimeout) {
        this.win.clearTimeout(this._loadingTimer);
      }
      this._loadingTimer = null;
      this.setLoadingHint(false);
    }

    /**
     * 「加载中…」那个小药丸。**运行时造出来的，不带 id** ——
     * index.html 里的 id 被测试逐个点数过（dom-stub 按 id 正则扫出来），
     * 为它加一个带 id 的元素就得同步 mount() 清单和测试里的计数，不值当。
     * 样式也内联在这一处，省得为一句提示去动 style.css。
     */
    loadingEl() {
      if (this._loadingEl) return this._loadingEl;
      const host = this.doc.getElementById('stage')
                || this.doc.getElementById('app')
                || this.doc.body;
      if (!host || !host.appendChild) return null;

      const node = el(this.doc, 'div', 'loading-hint', '加载中…');
      node.setAttribute('style',
        'position:fixed;left:50%;top:14%;transform:translateX(-50%);z-index:30;' +
        'padding:5px 16px;border-radius:999px;font-size:13px;letter-spacing:2px;' +
        'color:rgba(232,224,208,.85);background:rgba(12,10,16,.55);' +
        'border:1px solid rgba(200,175,120,.32);pointer-events:none;' +
        'opacity:0;transition:opacity .25s ease;');
      host.appendChild(node);
      this._loadingEl = node;
      return node;
    }

    setLoadingHint(on) {
      const node = this.loadingEl();
      if (node) node.style.opacity = on ? '1' : '0';
    }

    /* ---------------- 开始界面 ---------------- */

    /** 开始界面开着的时候，剧情不该被推进（否则空格会把第一句跳过去） */
    get titleOpen() {
      const s = this.els['title-screen'];
      return !!(s && s.classList.contains('on'));
    }

    showTitleScreen() {
      const s = this.els['title-screen'];
      if (!s) return this;
      // 背景用 story.json 里 titleBackground 指向的那张（马车图）
      const bg = this.els['title-bg'];
      if (bg) {
        const asset = this.engine.assets[CONFIG.titleBackground];
        bg.style.backgroundImage = asset
          ? 'url("' + imageSrc(CONFIG.titleBackground, asset) + '")'
          : 'none';
      }
      s.classList.add('on');
      this.syncPauseBtn(this.view);   // 开始界面开着时没有「暂停」这一说
      return this;
    }

    hideTitleScreen() {
      const s = this.els['title-screen'];
      if (s) s.classList.remove('on');
      this.syncPauseBtn(this.view);
      return this;
    }

    /* ---------------- 顶部提示 ---------------- */

    showPovBanner(info) {
      const box = this.els['pov-banner'];
      if (!info) { box.textContent = ''; box.classList.remove('on'); return; }
      box.textContent = '';
      box.appendChild(el(this.doc, 'div', 'pov-line', '◆ ' + info.line));
      const hint = (info.pov && info.pov.hint) || '';
      if (hint) box.appendChild(el(this.doc, 'div', 'pov-hint', hint));
      box.classList.add('on');
    }

    showTitle() {
      const t = this.engine.currentTitle();
      this.els['title-bar'].textContent = t;
      const pov = this.engine.povInfo.displayName || this.engine.pov || '';
      const mode = this.engine.povInfo.mode === 'observer' ? '观察者' : '扮演';
      this.els['title-bar'].setAttribute('data-pov', pov + '（' + mode + '）');
    }

    /* ---------------- 台词 ---------------- */

    showLine(view) {
      const e = this.engine;
      this.setBackground((view.context || e.currentArt()).bg);
      const slots = this.resolveSlots(view);
      this.setPortrait(slots.left, 'left');
      this.setPortrait(slots.right, 'right');
      this.setSpeaking('left', slots.leftLit);
      this.setSpeaking('right', slots.rightLit);

      const plate = this.els['speaker-plate'];
      if (view.narration) {
        plate.textContent = '';
        plate.classList.add('narration');
      } else {
        plate.textContent = view.name;
        plate.classList.remove('narration');
        if (view.color) plate.style.color = view.color;
      }

      this.setDialogueOpen(true);
      this.typeText(view.line.text, view);
    }

    /** 打字机。系统开了「减少动画」就直接出全文 */
    typeText(text, view) {
      this.stopTyping();
      const target = this.els['dialogue-text'];
      target.textContent = '';

      if (this.reducedMotion || !this.win || !this.win.setInterval) {
        target.textContent = text;
        this.finishTyping(view);
        return;
      }

      let i = 0;
      this.locked = true;
      this._pending = { text, view };
      this._typing = this.win.setInterval(() => {
        i += 1;
        target.textContent = text.slice(0, i);
        if (i >= text.length) this.finishTyping(view);
      }, CONFIG.typeSpeed);
    }

    /** 打字完成（或玩家点击跳过）：解锁推进 */
    finishTyping(view) {
      this.stopTyping();
      this.locked = false;
      const v = view || (this._pending && this._pending.view);
      this.els['dialogue-text'].textContent = v && v.line ? v.line.text : this.els['dialogue-text'].textContent;
      if (v && v.total) {
        this.els['next-hint'].textContent = v.index + 1 >= v.total ? '继续 ▶' : (v.index + 1) + ' / ' + v.total;
      }
      this._pending = null;
      this.notify();
    }

    stopTyping() {
      if (this._typing && this.win && this.win.clearInterval) this.win.clearInterval(this._typing);
      this._typing = null;
    }

    /* ---------------- 选项 ---------------- */

    /**
     * 把按钮填进某个容器。选项栏和换装浮层里的那排衣服共用这一份 ——
     * 「点一下就没了」之外，两边长得也该一样。
     */
    fillChoiceButtons(host, choices) {
      while (host.firstChild) host.removeChild(host.firstChild);
      /* 选项刚出现时**一项都不选中、也不高亮**。
         这里要是顺手替玩家选上第一项，回车就会变成「默认确认第一项」——
         他还没读完选项，剧情已经按第一项走掉了。
         「选中」只能来自玩家自己的动作：↑↓（见 moveKey）、数字键、鼠标点击。 */
      this.keyIndex = -1;
      this.paintKey();          // 顺带把上一轮留在两个容器里的高亮擦干净
      for (const c of choices) {
        const btn = this.doc.createElement('button');
        btn.className = 'choice-btn' + (c.enabled ? '' : ' locked') + (c.worn ? ' worn' : '');
        btn.setAttribute('data-index', String(c.index));
        btn.disabled = !c.enabled;

        btn.appendChild(el(this.doc, 'span', 'choice-key', String(c.index + 1)));
        btn.appendChild(el(this.doc, 'span', 'choice-text', c.text));
        // 选项上不再挂解释性提示（hint）—— 那是「这个选项是什么价值观 / 会怎么样」，
        // 交给玩家自己读。数据里的 hint 字段原样留着，只是不画出来。
        if (c.worn) btn.appendChild(el(this.doc, 'span', 'choice-worn', '✔ 现在穿着'));
        if (!c.enabled) btn.appendChild(el(this.doc, 'span', 'choice-lock', '🔒 ' + c.lockedHint));

        // click 会被下面的统一事件代理接管，这里只负责把焦点丢掉，
        // 免得按钮留着焦点、空格键又触发一次点击
        btn.addEventListener('click', () => { btn.blur(); });
        host.appendChild(btn);
      }
    }

    /**
     * 把选项栏清空。点完任何一个选项都要立刻收掉 ——
     * 否则按钮会一直挂在屏幕下半截，正好压在立绘的裙摆上。
     * 只清子节点、不加类、不动布局，所以对话框的收放不会让选项跳动。
     */
    hideChoices() {
      const host = this.els.choices;
      if (host) while (host.firstChild) host.removeChild(host.firstChild);
    }

    showChoices(view) {
      const e = this.engine;
      this.setBackground((view.context || e.currentArt()).bg);
      // 选项是「玩家替当前视角角色做决定」：左槽是 TA，亮着；右槽没人。
      // 不过在自由活动的房间里，右槽要站着房间里那个人（见 resolveSlots）。
      const slots = this.resolveSlots(view);
      this.setPortrait(slots.left, 'left');
      this.setPortrait(slots.right, 'right');
      this.setSpeaking('left', slots.leftLit);
      this.setSpeaking('right', slots.rightLit);

      this.fillChoiceButtons(this.els.choices, view.choices);
      this.setDialogueOpen(false);         // 上一句话让位，收起来
      this.els['next-hint'].textContent = '';
      this.notify();
    }

    /* ---------------- 换装浮层 ---------------- */

    get outfitOpen() {
      const s = this.els['outfit-screen'];
      return !!(s && s.classList.contains('on'));
    }

    hideOutfit() {
      const s = this.els['outfit-screen'];
      if (s) s.classList.remove('on');
      return this;
    }

    /**
     * 换装浮层：对话框收起、全身立绘居中、背景交给 #outfit-veil 糊掉。
     * 全身图**不能**走 setPortrait —— 那套是左右两栏的槽位（有 .speaking 缩放和
     * --portrait-lift 定位），居中是另一回事，所以这里自己一层。
     */
    showOutfit(view) {
      const host = this.els['outfit-screen'];
      if (!host) return this;

      host.classList.add('on');
      this.setDialogueOpen(false);       // 浮层里没有对话框，收起来最干净
      this.stopTyping();                 // 免得打字机在收起的框里继续跑

      const key = view.full || null;
      const asset = key ? this.engine.assets[key] : null;
      const grid = this.els['outfit-grid-host'];
      grid.style.display = '';
      setChildren(grid, key ? buildPixelGrid(this.engine, key, this.doc) : null);
      this.applyImageLayer(this.els['outfit-image'], grid, key, asset);

      const box = this.els['outfit-line'];
      while (box.firstChild) box.removeChild(box.firstChild);
      const line = view.line;
      if (line) {
        const who = this.engine.characters[line.speaker] || {};
        if (!who.narration) box.appendChild(el(this.doc, 'span', 'outfit-speaker', who.displayName || line.speaker));
        box.appendChild(el(this.doc, 'span', 'outfit-text', line.text || ''));
      }

      this.fillChoiceButtons(this.els['outfit-choices'], view.choices);
      this.els['next-hint'].textContent = '';
      this.notify();
      return this;
    }

    /* ---------------- 插画过场 ---------------- */

    /**
     * 过场插画整屏铺一层：一幅图 + 一句原文 + 一行提示，按空格关掉。
     *
     * **DOM 是运行时造的，不带 id** —— `06_测试/dom-stub.cjs` 是按 index.html 里的
     * `id="..."` 建元素的，往那儿加东西就得同步 mount() 清单和 ui.test 的计数；
     * 而这一层本来也不参与 #app 的栅格，索性整块挂在 <body> 底下。
     */
    buildCutscene() {
      const doc = this.doc;
      if (!doc.body) return this;               // 替身 DOM 没有 body 就跳过，不动主流程

      if (this._cut) doc.body.removeChild(this._cut.host);   // mount() 调两次也不重复铺

      const host = el(doc, 'div', 'cut-screen');
      const frame = el(doc, 'div', 'cut-frame');
      const grid = el(doc, 'div', 'cut-grid-host');
      const image = el(doc, 'div', 'cut-image');
      frame.appendChild(grid);
      frame.appendChild(image);

      const caption = el(doc, 'div', 'cut-caption');
      const title = el(doc, 'div', 'cut-title');
      const line = el(doc, 'div', 'cut-line');
      const hint = el(doc, 'div', 'cut-hint', '按空格继续');
      caption.appendChild(title);
      caption.appendChild(line);
      caption.appendChild(hint);

      host.appendChild(frame);
      host.appendChild(caption);
      // 点画面上任何一处也收 —— 和对话框一样，不必非按空格
      host.addEventListener('click', () => this.dismissCutscene());
      doc.body.appendChild(host);

      this._cut = { host, grid, image, title, line, hint };
      return this;
    }

    get cutsceneOpen() { return !!this._cutOpen; }

    /** 当前节点身上有没有「还没演过」的插画 */
    pendingCutscene() {
      const node = this.engine.node;
      const spec = node && node.cutscene;
      if (!this._cut || !spec || !spec.image) return null;
      if (this._cutShownNode === node.id) return null;      // 演过就不再铺第二次
      return spec;
    }

    /**
     * 铺上插画。台词那边照常往下走（进这个节点时它已经取了第一句），
     * 只是输入被挡住 —— 玩家关掉插画才看得见第一句话。
     */
    showCutscene(spec) {
      const box = this._cut;
      if (!box || !spec) return this;

      box.title.textContent = spec.title || '';
      box.line.textContent = spec.line || '';
      box.hint.textContent = spec.hint || '按空格继续';

      // 和别处一样两层：真图盖在像素占位上面，图到了再把占位收掉
      const asset = this.engine.assets[spec.image] || null;
      box.grid.style.display = '';
      setChildren(box.grid, buildPixelGrid(this.engine, spec.image, this.doc));
      this.applyImageLayer(box.image, box.grid, spec.image, asset);

      box.host.classList.add('on');
      this._cutOpen = true;
      this._cutShownNode = this.engine.node && this.engine.node.id;
      return this;
    }

    /** 收掉插画。玩家关它的那一下输入只用来关它，不顺手再往前推一格 */
    dismissCutscene() {
      if (!this._cutOpen) return false;
      if (this._cut) this._cut.host.classList.remove('on');
      this._cutOpen = false;
      return true;
    }

    hideCutscene() {
      if (this._cut) this._cut.host.classList.remove('on');
      this._cutOpen = false;
      return this;
    }

    /**
     * render() 的一个尾巴：这一格要是落在一个挂了 cutscene 的节点上，先把画铺上。
     * 只认 line 视图 —— 节点第一句一画出来就铺，铺完就记下 id 不再重铺。
     */
    renderCutscene(view) {
      if (this._cutOpen || !view || view.type !== 'line') return;
      const spec = this.pendingCutscene();
      if (spec) this.showCutscene(spec);
    }

    /* ---------------- 结局 ---------------- */

    showEnd(view) {
      const host = this.els['end-screen'];
      host.classList.add('on');

      // 标题和副题跟着结局节点走 —— 第二幕之后就不再是「第一幕 · 完」了
      const node = (view && view.node) || this.engine.node || {};
      this.els['end-title'].textContent = node.title || '完';
      this.els['end-sub'].textContent = node.endSub || '';

      // 只有写了 continueTo、而且那一幕真的载入了的结局节点才有「继续下一幕」
      // （单独打开第一幕的 story.json 时后面那一幕不在，按钮就不该点得动）
      const next = (node.continueTo && this.engine.nodes[node.continueTo]) ? node.continueTo : null;
      const cont = this.els['end-continue'];
      cont.style.display = next ? '' : 'none';
      cont.setAttribute('data-next', next || '');
      // 按钮上写的是**去哪一幕/哪一天**，所以优先认节点自己写的 continueLabel。
      // 日常层的 hub 标题现在是地点名（「奥布里的房间」），拿它去拼就会变成
      // 「继续奥布里的房间 ▶」—— 幕间跨的是时间，不是地方。
      const target = (next && this.engine.nodes[next]) || {};
      cont.textContent = next
        ? ('继续' + (target.continueLabel || (target.title || '下一幕').split(' · ')[0]) + ' ▶')
        : '继续下一幕 ▶';

      // 「自由活动 ▶」：这个结局之后有没有安排自由活动，由剧本里的
      // freeRoam.hubs[].after 说了算（第二幕是最后一幕，它那个 hub 里就没有下一幕）
      const anchor = this.engine.roamAnchorAfter ? this.engine.roamAnchorAfter(node.id) : null;
      const roam = this.els['end-roam'];
      if (roam) {
        roam.style.display = anchor ? '' : 'none';
        roam.setAttribute('data-anchor', anchor || '');
      }

      const body = this.els['end-stats'];
      while (body.firstChild) body.removeChild(body.firstChild);
      for (const s of this.engine.statPanel()) {
        const row = el(this.doc, 'div', 'end-stat-row');
        row.appendChild(el(this.doc, 'span', 'end-stat-label', s.label));
        // 和状态面板同一个规矩：只给当前值，不写「x / 上限」
        row.appendChild(el(this.doc, 'span', 'end-stat-value', String(s.value)));
        body.appendChild(row);
      }
      this.notify();
    }

    hideEnd() {
      this.els['end-screen'].classList.remove('on');
    }

    /**
     * 从结局画面接着演下一幕：走进 continueTo 指的那个节点。
     * 不需要新的引擎方法 —— enterNode() 内部本来就会把 ended 清掉；
     * 而且它拿的是上一个节点的 pov，从奥布里跨到西比拉时会照常弹视角提示。
     */
    continueNextAct() {
      const node = (this.view && this.view.node) || this.engine.node || {};
      const next = node.continueTo;
      if (!next || !this.engine.nodes[next]) return false;
      this.stopTyping();
      this.locked = false;
      this.hideEnd();
      this.engine.enterNode(next);
      this.renderStats();
      this.render(this.engine.advance());
      return true;
    }

    /**
     * 从结局卡片进「幕间自由活动」。落点是 showEnd() 写在 data-anchor 上的
     * 那个 hub —— 走的是引擎的 enterRoam()，之后的菜单全由状态机生成。
     */
    enterRoamFromEnd() {
      const btn = this.els['end-roam'];
      const anchor = btn && btn.getAttribute('data-anchor');
      if (!anchor) return false;
      const res = this.engine.enterRoam(anchor);
      if (!res.ok) { this.showToast('这里还进不去自由活动'); return false; }
      this.stopTyping();
      this.locked = false;
      this.hideEnd();
      this.renderStats();
      this.render(this.engine.advance());
      return true;
    }

    /* ---------------- 数值面板 ---------------- */

    renderStats() {
      const e = this.engine;
      const body = this.els['stats-body'];
      while (body.firstChild) body.removeChild(body.firstChild);

      if (e.showStats) {
        for (const s of e.statPanel()) {
          const row = el(this.doc, 'div', 'stat-row');
          row.appendChild(el(this.doc, 'span', 'stat-label', s.label));
          // 只给当前值。不画进度条、不写「x / 上限」——
          // 玩家按常识理解就是一把一百分的尺，界面不用替他解释。
          row.appendChild(el(this.doc, 'span', 'stat-value', String(s.value)));
          body.appendChild(row);
        }
        this.els['stats-panel'].classList.add('revealed');
      } else {
        this.els['stats-panel'].classList.remove('revealed');
      }
      this.els['stats-toggle'].setAttribute('data-on', e.showStats ? '1' : '0');
      this.els['stats-toggle'].textContent = '状态';
      this.notify();
    }

    toggleStats() {
      const on = this.engine.toggleStats();
      this.renderStats();
    }

    /* ---------------- 系统菜单（Esc） ---------------- */

    get menuOpen() {
      const s = this.els['sys-menu'];
      return !!(s && s.classList.contains('on'));
    }

    openMenu() {
      this.renderKeysPanel(false);
      this.els['sys-menu'].classList.add('on');
    }

    closeMenu() {
      this.els['sys-menu'].classList.remove('on');
      this.renderKeysPanel(false);
    }

    toggleMenu() {
      if (this.menuOpen) this.closeMenu(); else this.openMenu();
    }

    toggleKeysPanel() {
      this.renderKeysPanel(!this.els['sys-keys-panel'].classList.contains('on'));
    }

    /**
     * 快捷键一览。**只列真的能按的键** —— 这里写什么，手上就得能按出什么来
     * （见 onKeyDown）。「打开日记」没有键，就照实写它是 HUD 上那颗按钮。
     */
    renderKeysPanel(on) {
      const host = this.els['sys-keys-panel'];
      while (host.firstChild) host.removeChild(host.firstChild);
      host.classList.toggle('on', !!on);
      this.els['sys-keys'].setAttribute('data-on', on ? '1' : '0');
      if (!on) return;
      const rows = [
        ['空格 / 回车 / 左键', '继续下一句（选项出现时不算）'],
        ['↑ / ↓', '选项上下移动；还没选中时 ↓ 进第一项、↑ 进最后一项'],
        ['1 – 9', '直接选第 n 项'],
        ['Enter', '确认已选中的那一项（没选中前按它不会选）'],
        ['Esc', '打开 / 关闭这个菜单'],
        ['V', '打开 / 关闭状态'],
        ['P', '剧情中途暂停（能暂停的地方才有）'],
        ['Ctrl + S / Ctrl + L', '存档 / 读档'],
        ['R', '重新开始'],
        ['——', '日记：HUD 上的【日记】按钮（没有按键）'],
      ];
      for (const [k, v] of rows) {
        const row = el(this.doc, 'div', 'sys-key-row');
        row.appendChild(el(this.doc, 'span', 'sys-key-name', k));
        row.appendChild(el(this.doc, 'span', 'sys-key-desc', v));
        host.appendChild(row);
      }
    }

    /**
     * 退出游戏。浏览器只在「这个窗口是脚本开的」时才让 close()，
     * 所以关不掉的时候退回开始界面 —— 效果一样是「不玩了」，
     * 而且进度还在 localStorage 里。
     */
    quitGame() {
      this.closeMenu();
      if (this.win && typeof this.win.close === 'function') {
        try { this.win.close(); } catch (err) { /* 跨源/非脚本开的窗，浏览器会拒 */ }
      }
      this.restart();
    }

    /* ---------------- 浮字提示 ---------------- */

    showToast(text) {
      const host = this.els.toast;
      const node = el(this.doc, 'div', 'toast-item', text);
      host.appendChild(node);
      if (this.win && this.win.setTimeout) {
        this.win.setTimeout(() => { if (node.parentNode) node.parentNode.removeChild(node); }, 2600);
      }
    }

    /**
     * 右上角那颗小灯：本地存档到底能不能用。
     * 元素 id 还叫 server-dot（index.html / style.css / 测试都认它），
     * 但它现在报的是 localStorage 的状态，不是服务器。
     */
    setSaveState(on, text) {
      const dot = this.els['server-dot'];
      dot.classList.toggle('online', !!on);
      dot.classList.toggle('offline', !on);
      dot.textContent = text || (on ? '本地存档可用' : '本地存档不可用');
    }

    notify() {
      if (this.hooks.onState) this.hooks.onState(this.engine, this.view);
    }

    /* ===================================================================
     * 主循环：advance -> 渲染
     * =================================================================== */

    render(view) {
      this.view = view;
      if (!view) return this;
      this.hideEnd();
      // 兜底：任何一次重画都不该留着上一轮的按钮
      // （真正「点一下就消失」是在 choose() 里，那里更快）
      this.hideChoices();

      if (view.type === 'line') {
        this.hideOutfit();
        this.showTitle();
        this.showLine(view);
      } else if (view.type === 'choices') {
        this.hideOutfit();
        this.showTitle();
        this.showChoices(view);
      } else if (view.type === 'outfit') {
        this.showTitle();
        this.showOutfit(view);
      } else if (view.type === 'end') {
        this.hideOutfit();
        this.showTitle();
        // 结局屏上主视角角色留在左槽、压暗；右槽没人；对话框收起
        this.setPortrait(((view.node && view.node.art) || {}).portrait, 'left');
        this.setPortrait(null, 'right');
        this.setSpeaking('left', false);
        this.setSpeaking('right', false);
        this.setDialogueOpen(false);
        this.showEnd(view);
      }
      this.renderCutscene(view);
      this.syncPauseBtn(view);
      // 画完这一格，顺手把下一格要用的图悄悄拉下来（拉哪几张由引擎说了算）
      this.prefetch(this.engine.upcomingAssets(CONFIG.prefetchLimit));
      return this;
    }

    /**
     * 「暂停 (P)」/「回到剧情 (P)」按钮的显隐与字面。
     *
     * 标题屏 / 结局屏 / 从结局卡片进的自由活动都不显示 —— 那几种情况下没有
     * 「原来的剧情」可回，按了也没意义。放在 render() 末尾而不是 renderStats()
     * 里，是因为 render() 各分支并不都调 renderStats()。
     */
    syncPauseBtn(view) {
      const btn = this.els['pause-btn'];
      if (!btn) return;
      const e = this.engine;
      const inRoam = e.isFreeRoamNode(e.node);
      const storyView = !!view && (view.type === 'line' || view.type === 'choices');
      const canPause = e.paused || (storyView && !inRoam && !e.ended && !this.titleOpen);
      btn.style.display = canPause ? '' : 'none';
      btn.textContent = e.paused ? '回到剧情 (P)' : '暂停 (P)';
    }

    /** 暂停 / 回来：两个薄封装，和 continueNextAct() 同构 */
    togglePause() {
      return this.engine.paused ? this.resumeFromStory() : this.pauseToStory();
    }

    pauseToStory() {
      const res = this.engine.pauseToStory();
      if (!res.ok) return false;   // 不可用就静默忽略，玩家可能只是误按
      this.stopTyping();
      this.locked = false;
      this.hideEnd();
      this.renderStats();
      this.render(this.engine.advance());
      return true;
    }

    resumeFromStory() {
      const res = this.engine.resumeFromStory();
      if (!res.ok) return false;
      this.stopTyping();
      this.locked = false;
      this.hideEnd();
      this.renderStats();
      this.render(this.engine.advance());
      return true;
    }

    /** 推进一格。打字没完成时，先把当前这行补全 */
    step() {
      if (this._cutOpen) { this.dismissCutscene(); return; }   // 先关插画，这一下不往前推
      if (this.locked) {
        this.finishTyping(this._pending && this._pending.view);
        return;
      }
      if (this.view && this.view.type === 'end') return;
      this.render(this.engine.advance());
    }

    start() {
      this.hideEnd();
      this.hideTitleScreen();
      this.engine.start();
      this.renderStats();
      this.render(this.engine.advance());
    }

    restart() {
      this.stopTyping();
      this.locked = false;
      this.hideEnd();
      this.hideCutscene();
      this.start();
      // 重来一次 -> 退回开始界面（story 已经 reset 到开头，点「开始游戏」就继续）
      this.showTitleScreen();
    }

    /** 从开始界面进场：剧情其实已经在第一句上了，只要把那一层收掉 */
    begin() {
      this.hideTitleScreen();
    }

    choose(index) {
      if (this._cutOpen) { this.dismissCutscene(); return false; }   // 插画挡着，选不了
      const res = this.engine.choose(index);
      if (!res.ok) {
        this.showToast(res.reason === 'locked' ? '还不能选：' + res.lockedHint : '选不了这个选项');
        return false;
      }
      // 立刻收掉按钮：点下去到下一句画出来之间还有 toast / 数值面板两拍，
      // 那两拍里按钮要是还挂着，就正好压在立绘上（这就是之前那个遮挡）
      this.hideChoices();
      // 剧情过程中不再弹数值反馈（res.notes 是「她看你的眼神软了一点」那一类）。
      // 关系的变化交给后续对白、日记、换装里的反应去表达；
      // 玩家想看当前值，按「状态」自己翻。
      this.renderStats();          // 数值可能变了
      this.render(this.engine.advance());
      return true;
    }

    /* ===================================================================
     * 输入
     * =================================================================== */

    bindInput() {
      const doc = this.doc;
      const win = this.win;

      doc.addEventListener('keydown', (ev) => this.onKeyDown(ev));

      // 点对话框推进（点选项按钮不算）。开始界面开着时不算——
      // 真浏览器里那层会挡住点击，替身 DOM 没有命中测试，所以这里显式挡一下。
      this.els['dialogue-box'].addEventListener('click', () => {
        if (this.titleOpen) return;
        if (this.view && this.view.type === 'line') this.step();
      });

      // 选项用事件代理：将来动态加按钮也不用重新绑
      const onChoiceClick = (ev) => {
        const btn = ev.target && ev.target.closest ? ev.target.closest('.choice-btn') : null;
        if (!btn || btn.disabled) return;
        const idx = Number(btn.getAttribute('data-index'));
        if (Number.isInteger(idx)) this.choose(idx);
      };
      this.els.choices.addEventListener('click', onChoiceClick);
      // 换装浮层里那排衣服走同一个 choose()，只是按钮在另一层
      this.els['outfit-choices'].addEventListener('click', onChoiceClick);

      this.els['title-start'].addEventListener('click', () => this.begin());
      this.els['end-continue'].addEventListener('click', () => this.continueNextAct());
      this.els['end-roam'].addEventListener('click', () => this.enterRoamFromEnd());
      this.els['stats-toggle'].addEventListener('click', () => this.toggleStats());
      this.els['pause-btn'].addEventListener('click', () => this.togglePause());
      this.els['save-btn'].addEventListener('click', () => this.save());
      this.els['load-btn'].addEventListener('click', () => this.load());

      // 系统菜单（Esc）
      this.els['sys-continue'].addEventListener('click', () => this.closeMenu());
      this.els['sys-keys'].addEventListener('click', () => this.toggleKeysPanel());
      this.els['sys-title'].addEventListener('click', () => { this.closeMenu(); this.restart(); });
      this.els['sys-quit'].addEventListener('click', () => this.quitGame());
      // 点浮层外侧也收起来 —— 和别的浮层一个手感
      this.els['sys-menu-veil'].addEventListener('click', () => this.closeMenu());

      if (win) {
        win.addEventListener('resize', () => { /* 网格用 1fr 自适应，不需要重算 */ });
      }
    }

    onKeyDown(ev) {
      const key = ev.key;
      const mod = ev.ctrlKey || ev.metaKey;

      // 组合键优先处理并 return，否则 Ctrl+R 会顺手把游戏重开
      if (mod) {
        if (key === 's' || key === 'S') { ev.preventDefault(); this.save(); return; }
        if (key === 'l' || key === 'L') { ev.preventDefault(); this.load(); return; }
        return;
      }

      // 开始界面开着的时候只认「开始」这一件事，免得空格把第一句跳过去
      if (this.titleOpen) {
        if (key === ' ' || key === 'Enter') { ev.preventDefault(); this.begin(); }
        return;
      }

      // 插画铺着的时候，这一下输入只用来关它 —— 否则空格会一口气滑过两格
      if (this._cutOpen) {
        if (key === ' ' || key === 'Enter' || key === 'Escape') { ev.preventDefault(); this.dismissCutscene(); }
        return;
      }

      // 系统菜单开着的时候，这一下输入只归它管 —— 否则空格会顺手推一句剧情
      if (this.menuOpen) {
        if (key === 'Escape') { ev.preventDefault(); this.closeMenu(); }
        return;
      }

      if (key === 'Escape') { ev.preventDefault(); this.openMenu(); return; }
      if (key === 'v' || key === 'V') { this.toggleStats(); return; }
      if (key === 'r' || key === 'R') { this.restart(); return; }
      if (key === 'p' || key === 'P') { this.togglePause(); return; }   // 用不上时它自己会拒绝

      /* 上下选选项。选项刚出现时**没有**选中项（见 fillChoiceButtons），
         所以第一次按方向键是「进入」而不是「移动」：
         ↓ 进第一个可用项、↑ 进最后一个可用项。 */
      if (key === 'ArrowDown' || key === 'ArrowUp') {
        ev.preventDefault();
        this.moveKey(key === 'ArrowDown' ? 1 : -1);
        return;
      }

      /* 选项屏上（普通选项栏 / 换装浮层那一排衣服），回车只用来**确认此刻
         明确选中的那一项**。一项都没选中时把这一下输入拦下来，但什么也不做 ——
         既不替玩家选中第一项，也不把它当成「继续下一句」往下推。
         空格在这两处同理：它不该把还没做决定的选项屏推过去。 */
      if (this.atChoiceScreen()) {
        if (key === 'Enter') {
          ev.preventDefault();
          const at = this.keyedIndex();
          if (at >= 0) this.choose(at);
          return;
        }
        if (key === ' ') { ev.preventDefault(); return; }
      }

      if (key === ' ' || key === 'Enter') {
        ev.preventDefault();               // 免得滚页 / 二次触发按钮
        this.step();
        return;
      }

      if (key >= '1' && key <= '9') {
        const idx = Number(key) - 1;
        const v = this.view;
        // 换装浮层里的那排衣服也认数字键（都是 view.choices）
        if (v && (v.type === 'choices' || v.type === 'outfit') && idx < v.choices.length) this.choose(idx);
      }
    }

    /** 当前可选的项（灰着的不算） */
    choiceList() {
      const v = this.view;
      if (!v || (v.type !== 'choices' && v.type !== 'outfit')) return [];
      return v.choices;
    }

    /** 此刻是不是停在选项屏上（普通选项栏或换装浮层那一排衣服） */
    atChoiceScreen() {
      const v = this.view;
      return !!v && (v.type === 'choices' || v.type === 'outfit');
    }

    /**
     * 此刻**明确选中**的那一项的下标；-1 = 一项都没选中。
     *
     * 「选中」只能是玩家自己按出来的（↑↓、数字键、鼠标），选项刚出现时是 -1。
     * 灰掉的那一项永远不算选中 —— 界面这一层也不许确认它
     * （引擎那边 choose() 还会再拒一次，两道都留着）。
     */
    keyedIndex() {
      if (!this.atChoiceScreen()) return -1;
      const c = this.view.choices[this.keyIndex];
      if (!c || c.enabled === false) return -1;
      return this.keyIndex;
    }

    /**
     * ↑↓ 移动高亮。没有选中项的时候不叫「移动」，叫「进入」：
     * delta > 0（↓）进第一个可用项、delta < 0（↑）进最后一个可用项。
     *
     * delta 为 0 表示「只是问一句现在选着哪个」—— 纯查询，不改状态。
     * 这一点是刻意的：回车要靠它判断「到底选了没有」，
     * 不能让它顺手替玩家把第一项选上（那就又变成「默认确认第一项」了）。
     * 返回 true 说明此刻确实有一项被选中。
     * 高亮只画在屏幕上，不碰引擎。
     */
    moveKey(delta) {
      const list = this.choiceList();
      const usable = list.map((c, i) => (c.enabled === false ? -1 : i)).filter((i) => i >= 0);
      if (!usable.length) return false;
      if (delta === 0) return this.keyedIndex() >= 0;      // 只问，不选

      const at = usable.indexOf(this.keyIndex);
      if (at < 0) this.keyIndex = delta > 0 ? usable[0] : usable[usable.length - 1];
      else this.keyIndex = usable[(at + delta + usable.length) % usable.length];
      this.paintKey();
      return true;
    }

    /**
     * 把高亮画到按钮上。keyIndex 是 -1（一项都没选中）时这一步就是「全擦掉」——
     * 选项刚出现、玩家还没按 ↑↓ 的时候，屏幕上不该有任何一项是亮的。
     */
    paintKey() {
      const hosts = [this.els.choices, this.els['outfit-choices']];
      for (const host of hosts) {
        if (!host) continue;
        for (const btn of host.children) {
          const on = Number(btn.getAttribute('data-index')) === this.keyIndex;
          btn.classList.toggle('keyed', on);
        }
      }
    }

    /* ===================================================================
     * 存档：存在浏览器自己的 localStorage 里
     * -------------------------------------------------------------------
     * 网页是纯静态的（部署在 Vercel 上，后面没有服务器可调），所以存档
     * 就落在玩家这台机器上：换设备、清浏览数据就没了，这是静态站的代价。
     *
     * 引擎那边只提供 snapshot() / restore() 这一对纯数据的接口，
     * 「存到哪儿」完全是这一层的事 —— 所以改成 localStorage，engine.js
     * 一个字都不用动，连存档格式（version / nodeId / stats / history）
     * 都和以前一模一样。
     *
     * 三个失败点都得接住：拿不到 localStorage（无痕模式）、写不进去（配额满）、
     * 读出来的东西不对（手改过 / 别的版本留下的）。存档坏了不该让页面白屏。
     * =================================================================== */

    /** 本地存档读写成功；返回快照本身（失败返回 null） */
    save() {
      const store = localStore(this.win);
      if (!store) {
        this.setSaveState(false);
        this.showToast('这个浏览器不让存本地数据（无痕模式？）');
        return null;
      }
      const snap = this.engine.snapshot();
      try {
        store.setItem(CONFIG.storageKey, JSON.stringify(snap));
      } catch (err) {
        this.setSaveState(false);
        this.showToast('保存失败：' + ((err && err.message) || '浏览器不让我写'));
        return null;
      }
      this.setSaveState(true);
      // 用去过的节点数而不是 history.length：中途暂停会额外压两条进去，那样步数会虚高
      this.showToast('已保存到这台电脑的浏览器（第 ' + (this.engine.visited.size) + ' 步）');
      return snap;
    }

    load() {
      const store = localStore(this.win);
      if (!store) {
        this.setSaveState(false);
        this.showToast('这个浏览器不让读本地数据（无痕模式？）');
        return null;
      }

      const raw = store.getItem(CONFIG.storageKey);
      if (!raw) {
        this.showToast('还没有存档 —— 先按「存档」存一份');
        return null;
      }

      let snap;
      try {
        snap = JSON.parse(raw);
      } catch (err) {
        this.showToast('存档读不出来：内容坏了');
        return null;
      }
      // 先自己拦一道：nodeId 对不上这一版剧本的话，restore() 会抛在半路上，
      // 那时候引擎已经改了一半（数值换了、节点没进），还不如压根不动它
      if (!snap || !snap.nodeId || !this.engine.nodes[snap.nodeId]) {
        this.showToast('存档读不出来：对不上这一版剧本');
        return null;
      }

      this.stopTyping();
      this.locked = false;
      this.hideEnd();
      this.hideCutscene();
      this.hideTitleScreen();       // 读档直接进场，不要停在开始界面
      this.engine.restore(snap);
      // 存档正好落在过场插画那个节点上时，别再让玩家看一遍 —— 他已经看过了
      this._cutShownNode = snap.nodeId;
      this.renderStats();
      this.render(this.engine.advance());
      this.setSaveState(true);
      this.showToast('已读取存档（回到 ' + this.engine.currentTitle() + '）');
      return snap;
    }

    /** 开场探一下能不能本地存档，顺便把那颗小灯点亮 / 灭掉 */
    checkStorage() {
      const store = localStore(this.win);
      let ok = false;
      if (store) {
        // 真写一个探针键再删掉：无痕模式下 localStorage 常常是「在，但不给写」
        try {
          const probe = CONFIG.storageKey + '.probe';
          store.setItem(probe, '1');
          store.removeItem(probe);
          ok = true;
        } catch (err) { ok = false; }
      }
      this.setSaveState(ok);
      return ok;
    }
  }

  /* ===================================================================
   * 4. 浏览器引导：拿到剧本 -> 建引擎 -> 挂上界面
   * =================================================================== */

  function boot() {
    const doc = document;
    const win = window;

    function fail(msg, detail) {
      const box = doc.getElementById('boot-error');
      if (box) { box.style.display = 'block'; box.textContent = msg + (detail ? '\n' + detail : ''); }
      if (win.console) console.error(msg, detail || '');
    }

    /** 读一份剧本 */
    function fetchStory(url) {
      return win.fetch(url, { cache: 'no-cache' }).then((res) => {
        if (!res.ok) throw new Error('HTTP ' + res.status + '：' + url);
        return res.json();
      });
    }

    /**
     * 顺着 meta.continues 把后面几幕的剧本也读进来。
     * 单一事实来源就是第一幕 meta 里那串路径 —— Node 那边（按幕合并自检）
     * 和这里用的是同一个字段，不会两边各记一份。
     */
    function loadAllStories(entryUrl, entryStory) {
      const stories = [entryStory];
      const pending = [{ url: entryUrl, story: entryStory }];
      const done = new Set([entryUrl]);

      function drain() {
        if (!pending.length) return Promise.resolve(stories);
        const cur = pending.shift();
        const rels = (cur.story.meta && cur.story.meta.continues) || [];
        return rels.reduce((chain, rel) => chain.then(() => {
          const url = resolvePath(rel, cur.url);
          if (done.has(url)) return null;
          done.add(url);
          return fetchStory(url).then((s) => { stories.push(s); pending.push({ url, story: s }); });
        }), Promise.resolve()).then(drain);
      }
      return drain();
    }

    // 剧本入口默认仍是页面同目录的 story.json（stage0 那样把本文件借去用的页面
    // 不设 ACT1_STORY_URL，就还按老约定找）。正式页面在 index.html 里先设好
    // window.ACT1_STORY_URL，指向 03_游戏运行文本 里的入口；之后各幕仍由
    // meta.continues 相对入口逐级解析。
    // **双击 index.html（file://）打不开** —— 浏览器不许 file:// 页面 fetch 本地
    // 文件（跟存档没关系，存档走 localStorage）。本地试玩请起静态服务器。
    const entryUrl = win.ACT1_STORY_URL || 'story.json';
    fetchStory(entryUrl)
      .then((first) => loadAllStories(entryUrl, first))
      .then((stories) => {
        const story = stories.length > 1 ? win.Act1Story.composeStories(stories) : stories[0];
        const engine = new win.Act1Story.StoryEngine(story);
        const report = engine.validate();
        if (!report.ok) throw new Error('剧本有错：' + report.errors.join(' / '));

        const ui = new Act1UI(engine, { doc: doc, win: win });
        ui.mount();
        // 必须走 ui.start()：它会 renderStats() 再 render(engine.advance())。
        // 别写成 render(engine.start())——start() 返回的是节点对象不是视图对象，
        // render() 里三个分支一个都不匹配，页面会一片空白。
        ui.start();
        ui.showTitleScreen();     // 开场先停在开始界面，点「开始游戏」再进正片
        ui.checkStorage();

        // 暴露给控制台，方便调试
        win.act1 = { engine, ui, story, report };
        if (doc.body) doc.body.classList.add('ready');
      })
      .catch((err) => {
        fail('剧本加载失败：' + err.message,
          '如果地址栏是 file:// 开头，请改用服务器打开：node server.js 然后访问 http://localhost:3000/act1');
      });
  }

  return {
    Act1UI,
    CONFIG,
    imageSrc,
    buildPixelGrid,
    resolvePath,
    boot,
  };
});
