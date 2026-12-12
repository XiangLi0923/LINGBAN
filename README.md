# 灵伴 · 暮光浮岛
给想养一位数字伙伴的玩家。在第一章《第一盏回声灯》里，两个人可以作出不同的选择，最后把同一盏灯带回家。

![暮色里的广场](docs/shots/title.png)

## 用了什么工具
- Godot 4.7.2 和 GDScript 驱动场景、存档、交互和声音。Windows 使用 C# 小启动器让存档跟着试玩文件夹走。
- Git 基线 372fd9e。开发分支 feature/echo-lantern。需要改玩法时先在分支加测试，保留一个可回退版本。

## 我怎么用
1. Windows 便携包在交付电脑 builds/Lingban-Windows-0.8.zip，完整解压后打开 Lingban.exe。源码仓库不附带引擎或玩家存档。
2. 跟随场景下方的绿色按钮。想自己探索，可以直接切换右上角的地点。详见 [试玩说明](PLAY.txt)。
3. 开发时用 Godot 4.7.2 打开 game/project.godot。打包请在干净的目录中运行 `./build.ps1 -Engine "本机路径\Godot_v4.7.2-stable_win64.exe"`，旁边须有同版控制台程序。脚本遇到已有输出目录会停止。
4. [验收与测试](docs/ROADMAP_AND_ACCEPTANCE.md) · [设计总纲](docs/GAME_BIBLE.md) · [主线](docs/NARRATIVE_SCRIPT.md) · [玩法](docs/GAMEPLAY_SYSTEMS.md) · [视听](docs/ART_UI_BIBLE.md) · [架构](docs/TECH_ARCHITECTURE.md) · [创作复盘](docs/CODEX_CREATIVE_REVIEW.md)

![把灯挂回窗边](docs/shots/window.png)

## 数据与来源
| 资料 | 出处 | 获取日期 | 等级 |
|---|---|---|---|
| 世界与玩法 | [委托人蓝图](docs/BLUEPRINT.md)及本次关于自主性、离线权限的答复 | 2026-12-12 | A |
| 旧版程序与素材 | 委托人原工程 lingban-native-v07，原包 lingban-v071-windows.zip | 2026-12-12 | A，原始工程证据，素材许可见视听文档 |
| 运行结果和画面 | 本机 Godot 输出、实际便携包、[13 张演示档截图](docs/shots/) | 2026-12-12 | A |
| 声音与新界面 | 本次原创代码，见 game/chimes.gd、dusk.gd、starlight.gd 等 | 2026-12-12 | A |

## 记录
过程见[工作日志](工作日志.md)，周报、审计及测试记录在 reports/。除特别注明外，本库新文档依据上表，适用同一获取日期与等级。
