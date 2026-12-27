# 06_测试

测试主体已迁到这里。入口仍然是 `run.cjs`，但它用 `06_测试/...` 路径启动各道检查。

```bash
node 06_测试/run.cjs              # 六道全跑：engine / ui / server / fidelity / daily / brew
node 06_测试/run.cjs engine       # 只跑一道
node 06_测试/shots.cjs            # 无头 Edge 截图 + 量真实尺寸（四个分辨率）
node 06_测试/shots.cjs --e2e      # 从开始界面真玩一遍
```

| 文件 | 管什么 |
|---|---|
| `run.cjs` | 总入口 |
| `harness.cjs` | 测试小框架（`t.eq` / `t.ok` / `suite`） |
| `dom-stub.cjs` | DOM 替身；元素按 `act1/index.html` 的 `id="..."` 正则扫 |
| `engine.test.cjs` | 引擎：节点计数、数值区间、枚举路径、视角切换、脱链留档 |
| `ui.test.cjs` | 界面：开始界面、立绘、背景、选项、对话框 |
| `server.test.cjs` | 存档接口、静态文件拦截、数值表 |
| `fidelity.cjs` | 原文核对：正查 + 反查 |
| `daily.test.cjs` | 日常层结构、日记、作者稿逐字核对 |
| `brew.test.cjs` | 熬药：材料、药方、评分、账目、界面 |
| `shots.cjs` | 无头截图；产物固定写到仓库根的 `tests/shots/`（已被 gitignore） |

## 旧路径兼容层

`stage0/walkthrough.cjs` 仍按旧路径 require 两个夹具：

- `tests/dom-stub.cjs` → 再导出 `06_测试/dom-stub.cjs`
- `tests/harness.cjs` → 再导出 `06_测试/harness.cjs`

它们只是**再导出**，不是第二份实现。不要在这两个旧路径里写测试逻辑。
`tests/shots/` 是截图输出目录，也不是测试代码。

## 存档

`server.test.cjs` 会读写 `act1/save.json`。脚本在运行前备份、运行后恢复；
如果原本没有该文件，运行后也会删掉它。涉及存档的测试前请另行备份用户存档。
