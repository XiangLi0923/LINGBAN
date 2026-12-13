# 灵伴 0.11 · 雾灯码头

Windows 内部试玩版。和灵伴借窗边的一盏灯，给居民留出一条静光或风响的夜路。离线可玩，旧版内容保留。

1. 本机双击 [Lingban.exe](builds/verified/lingban-harbor/Lingban.exe)。移动时请完整解压 [试玩包](builds/verified/Lingban-Windows-0.11-internal.zip) 到新目录。程序与存档均不入 Git。
2. 小屋点灯钩，到广场找小灰合灯，带回后点窗沿纸条或按 H。已有挂灯可直接看纸条。拒绝远行不影响这一章。
3. 选路线、布三桩、试走、确认点亮。回家看窗，再去码头。旧档导入和回退见 [试玩说明](PLAY.txt)。

Godot 4.7.2 负责游戏，C# 启动器让每份游戏各用自己的存档。[实测与局限](reports/harbor/验收.md) · [同场景对照](reports/harbor/对照.html) · [开源取舍](reports/harbor/开源取舍.md) · [包与素材台账](reports/harbor/manifest.md)。依据为 2026-12-13 至 14 日的委托资料、项目文件、上游源码和本机运行记录，均为 A 级一手来源。未完成独立试玩和外发许可核验。过程见工作日志和 reports。

---

以下为历史版本记录，启动目录以文首为准。

# 灵伴 0.10 · 雾渡
Windows 单机版。解压 builds/release/Lingban-Windows-0.10.zip 后双击 Lingban.exe。进屋点左上角「雾渡」。第一次进入也可以带回旧版伙伴。
![雾渡](docs/tide/lake3.png)
玩法见 PLAY.txt。Godot 4.7.2 驱动关卡，C# 启动器管理存档位置。来源、局限和自检见 [本次验收](reports/雾渡验收-2026-12-13.md)。下方保留前版记录。

# 灵伴 · 萤火来信 0.9
Windows 单机试玩版。和一只围着红围巾的小灵伴住进浮岛，把三段风景带回家，弹出一首歌。

![小屋](docs/release/final.png)

## 我怎么用
完整解压 builds/release/Lingban-Windows-0.9.zip，运行里面的 Lingban.exe。选「带回旧伙伴」可导入旧档。新建伙伴后不能再导入。详情见 [试玩说明](PLAY.txt)。

## 用了什么工具
Godot 4.7.2 负责游戏，C# 负责启动和存档位置。源码在 feature/living-island，基于 cbd204f。源码仓库不包含可执行文件，在干净副本用 build.ps1 -Engine 指定 Godot 4.7.2 Windows 运行程序即可生成压缩包。

## 数据与来源
2026-12-13 核对项目原始需求、旧版运行结果及两个开源项目的维护者说明，均按 A 级一手材料限定用途。图集为本次生成。详细来源、测试和可升级性见 [验收记录](reports/交付验收-2026-12-13.md)。过程见工作日志.md 和 reports/。

---

## 以下是 0.8 的历史说明，操作和构建路径以本页上方为准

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
