# 城堡门前音效 · 2026-11-10

这10个运行文件的原发布页均标记CC0。原文件包、许可文本、页面快照和校验记录保存在`版本2.0/音频源文件/门前环境_20261110/`；运行时不用联网。每份运行文件的SHA-256、原始压缩包成员名和处理方式见本目录`sources.json`。

| 运行文件 | 作者 / 原发布页 | 使用位置 |
|---|---|---|
| `foot_mud.ogg` | TinyWorlds · [Different steps](https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud) | 下车后泥地脚步 |
| `foot_wood_1.ogg`、`foot_wood_2.ogg`、`foot_wood_3.ogg` | 同上 | 木吊桥上的三种交替脚步 |
| `foot_stone.ogg` | 同上 | 进入石门洞后的脚步 |
| `cloth_1.ogg`、`cloth_2.ogg` | Kenney · [RPG Audio](https://kenney.nl/assets/rpg-audio) | 手帕递出、归还、收起及伞倾斜时的短布料声 |
| `carriage_creak.ogg` | Kenney · [RPG Audio](https://kenney.nl/assets/rpg-audio) | 下车时的木件吱声 |
| `bridge_land.ogg` | Kenney · [Impact Sounds](https://kenney.nl/assets/impact-sounds) | 吊桥落定时的一次木材撞击 |
| `chain_lower.wav` | bart · [Chain winch sounds](https://opengameart.org/content/chain-winch-sounds) | 放桥2.8秒期间的绞盘铁链声 |

[CC0许可](https://creativecommons.org/publicdomain/zero/1.0/)。保留作者署名，即使CC0不要求署名。bart明确说明其素材是合成金属点击声编排出的绞盘拟音，不是现场吊桥采录。本项目没有将其描述成实录或历史复原。

除`chain_lower.wav`外，运行文件均为压缩包内原文件的原样字节。铁链文件取原声前2.8秒、将左右声道合并为单声道、浮点转PCM16、峰值设为0.75，两端15毫秒淡化；原始压缩包仍保留。Godot播放时调音量和轻微音高，未覆写原文件。脚步源本身偏轻，使用各文件的独立增益，仍让雨声保留为环境底。

保留的候选：Iochi Glaucus · [Fabric Rustling](https://opengameart.org/content/fabric-rustling)，CC0长录音，原样归档但未接入运行；本段选择Kenney短布料声，避免把录音间的空白带入动作。Kenney音源包中的门、书本等其他声音留在原压缩包，尚未接入剧情。

## 实际触发

- 脚步累计实际位移后触发；站定不循环，泥地、桥面、门洞分别取音，限制同时播放的脚步数量。
- 布料与下车木件声跟随已有剧情事件，同一事件只触发一次。
- 铁链跟随放桥，落定即停，随后播放木撞击；替换原来的程序噪声占位。
- 静音、暂停、重播和换场均管理这些播放器。使用现有“车马声”音量栏控制动作声音；雨声和音乐仍独立。

## 试听

`artifacts/gate_audio_selected_preview.wav`：约11秒，按`sources.json`顺序串听10个原素材，每个间隔0.5秒，未经场景增益调平。

`artifacts/gate_audio_scene_preview.wav`：约30秒，从游戏Master总线实录。0–11秒下车与泥地脚步；12秒递手帕、14秒归还、15秒收起；17秒放桥、约20秒落桥并过桥；之后木桥及门洞脚步。为了试听压缩了中间的对话等待，不代表正式门前剧情时长。无角色语音。
