# 04_游戏程序

这里是**实际参与运行的程序文件**。页面仍从 `/act1/` 打开；引擎与界面骨架留在
`act1/`（`stage0/` 按旧相对路径引用它们），日常层与熬药系统已集中到本目录的 `系统/`。

## 加载顺序

`act1/index.html` 末尾按这个顺序加载：

```
act1/style.css
04_游戏程序/系统/daily.css
04_游戏程序/系统/brew.css

act1/engine.js
（设置 window.ACT1_STORY_URL）
act1/ui.js
04_游戏程序/系统/diary.js
04_游戏程序/系统/daily.js
04_游戏程序/系统/alchemy.js
04_游戏程序/系统/item-icons.js
04_游戏程序/系统/brew.js
04_游戏程序/系统/brew-ui.js
```

`act1/engine.js` 是纯逻辑；`act1/ui.js` 负责把它画成 DOM。日常层内部的分工：

**`alchemy.js` 提供数据 → `brew.js` 决定这一步做得怎么样 → `brew-ui.js` 把它画成浮层。**

## 文件在哪

| 系统 | 文件 |
|---|---|
| 剧情引擎、界面、终端入口 | `act1/engine.js`、`act1/ui.js`、`act1/style.css`、`act1/game.js` |
| 存档 / 静态服务器 | 根目录 `server.js` |
| 日常层 | `04_游戏程序/系统/daily.js` + `daily.css` |
| 日记本 | `04_游戏程序/系统/diary.js` |
| 熬药 · 数据 | `04_游戏程序/系统/alchemy.js` |
| 熬药 · 逻辑 | `04_游戏程序/系统/brew.js` |
| 熬药 · 界面 | `04_游戏程序/系统/brew-ui.js` + `brew.css` |
| 物品图占位 | `04_游戏程序/系统/item-icons.js` |
| 运行剧本 | `03_游戏运行文本/第一幕/` |
| 图片 | 运行时在 `images/`；中文名原图在 `05_美术资源/原始素材/` |
| 测试 | `06_测试/` |
| Stage 0 原型 | `stage0/`（独立，不改动） |

## 常用命令

```bash
node 06_测试/run.cjs              # 六道逻辑测试全跑
node 06_测试/run.cjs ui           # 只跑其中一道
node 06_测试/shots.cjs            # 无头 Edge 截图 + 量尺寸
node 06_测试/shots.cjs --e2e      # 从开始界面真玩一遍
node act1/game.js --validate      # 剧本自检
node server.js                    # http://localhost:3000/act1
node act1/game.js                 # 终端里直接玩
```

## 注意

- **不要把 `act1/engine.js`、`act1/ui.js`、`act1/style.css` 搬走**：`stage0/` 直接按这些相对路径加载。
- **不要把日常层脚本拆成第二个 `act1/` 副本**：这里就是唯一实现。
- `server.js` 不拦截 `/03_游戏运行文本` 和 `/04_游戏程序`；页面需要正常 fetch。
