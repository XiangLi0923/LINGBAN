# 灵伴 · Windows 桌面陪伴

[GitHub 版本与下载](https://github.com/XiangLi0923/LINGBAN/releases) · [设计与游戏迭代](docs/iteration/README.md)

## 现在试玩 · 桌角与浮光岛

1. 在 [v0.11.0-desktop.3](https://github.com/XiangLi0923/LINGBAN/releases/tag/v0.11.0-desktop.3) 下载 Windows ZIP，完整解压后双击 Lingban.exe。本机也可以直接打开 [EXE 安装包](builds/desktop-recheck/Lingban-Setup.exe)。进岛起名前可选「带回旧伙伴」导入旧档。
2. 鼠标停在灵伴身上约三分之一秒看 Codex 额度。单击摸头，双击回应爱心，拖动换位置。右键打开工作卡。托盘可分开关闭用量读取、徽标和悬停，或调整大小。
3. 从小卡或托盘选「进入浮光岛」，在小屋选「更多玩法」。F10 回桌面。再次运行同一启动器能找回工作卡。用 Tab、回车和 Esc 操作。
4. 工作卡里的「工作与连接」可选本机待办、手填会议提醒、城市天气和 DeepSeek 余额。默认都关闭。仅在应用内授权，不要在聊天里发送密钥。

Windows 负责桌角窗口，Godot 管理岛内画面和两处共享的照料进度。[首次安装复检](reports/desktop-recheck/验收.md) · [看图试玩](reports/glance/试玩对照.html) · [完整功能验收](reports/glance/验收.md) · [来源与许可](reports/glance/功能与来源.md) · [操作说明](PLAY.txt)。工作记录见《工作日志.md》和 reports。

## 首轮桌面包留档 · 以下双击和查询方式仅适用于旧包

打开后，灵伴住在桌角。需要一起工作时可以钉住用量卡，想回窗边就双击它。

1. 本机双击 [Lingban.exe](builds/desktop/lingban-harbor/Lingban.exe)。换个目录时把 [整个 ZIP](builds/desktop/Lingban-Desktop.zip) 解压到新的可写目录，保留同级文件及 bin。
2. 单击摸头，拖动换位置，右键喂食、专注或查 Codex 账号用量。用量只在点击后查询，读取失败可前往 [官方用量页](https://chatgpt.com/codex/settings/usage)。
3. 双击进原小屋。原 0.11 玩家可在起名前点「带回旧伙伴」。F10 或关小屋窗口回桌面。右键通知区的灵伴图标可以找回、隐藏或完全退出。

沿用原工程，Windows 原生窗口负责桌宠，Godot 4.7.2 负责照料规则、存档和小屋。[实机对照](reports/desktop/实机对照.html) · [验收与未测项](reports/desktop/验收.md) · [来源与许可](reports/desktop/功能对照与来源.md) · [包清单](reports/desktop/交付清单.md)。依据为 2026-12-14 至 15 日 A 级一手资料。过程见《工作日志.md》和 reports。当前为本地内部试玩，未公开发布。

---

下方是保留的原版及回退入口。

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
