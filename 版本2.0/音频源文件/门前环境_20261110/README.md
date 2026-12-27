# 门前环境音源

2026-11-10，从原发布页核对许可后下载。保留原压缩包/录音、原网页快照、作者和SHA-256，见`sources.json`。不运行压缩包中的程序或脚本。

- Kenney Impact Sounds：130种碰撞与脚步候选，CC0。
- Kenney RPG Audio：50种RPG短音效候选，CC0。
- bart Chain winch sounds：9份绞盘拟音，CC0；作者说明为合成与编排。
- TinyWorlds Different steps：木、石、泥等材质脚步，CC0。
- Iochi Glaucus Fabric Rustling：布料长录音备选，CC0。

运行时只使用筛选出的10个文件，位于`版本2.0/游戏工程/assets/audio/gate/`，详见该目录的`CREDITS.md`和`sources.json`。原有雨声、马蹄拟音和来路音乐仍在`assets/audio/opening/`。

`acquire_gate_audio.py`从原站下载；`prepare_gate_audio.py`选取和处理；`verify_gate_audio.py`核验源包及运行文件；`preview_gate_audio.gd`输出单个素材串听，`capture_gate_audio.gd`录制实际场景混音。
