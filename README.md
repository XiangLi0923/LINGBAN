# 灵伴 0.6 · 叶间绘本

这是从 0.5 提交 1e69d81 建立的 work/v0.6-kept-memories 工作树。Windows 试玩包位于上一级项目的 builds/lingban-test-0.6/，双击 Lingban.exe。先读随包的《开始试玩.txt》。

本轮给窗边落叶、小石、小屋花笺、花角叶签和路边石子画增加可点击的来历页，并提供最多六页的珍藏。每页读实际发生的经过、参与方式、原因和留下的变化。旧玩法继续保留，0.1—0.5 进度通过首次创建页只读带入。

## 这轮怎么玩

1. 在小屋点窗边小物或花笺；也可以点「看看物件的来历」。花园里点叶签、石子画或回想按钮。
2. 下拉菜单可切换已经拥有的物件；选「珍藏这一页」，再从手记「翻开珍藏页」重读。
3. 花笺换新时，物件页显示最新一茬；仍在珍藏里的旧页保留。六页满后先移出一页，不会自动替换。
4. 移出珍藏不会改变物件和现有手记。物件来源与珍藏独立于最近 36 条花园记录；未珍藏的历次旧花笺不保证永久保存。
5. 旧档来历只从还在的实际记录恢复。详细经过已丢失时会如实提示，不生成替代经历，也不能珍藏没有来源的页。

## 工程入口

| 文件 | 负责的部分 |
|---|---|
| project.godot、main.tscn、main.gd | 启动、交互、手记、窄屏布局与游戏循环 |
| garden.gd | 意向、共同经历、居民来访、小念头、物件来源与珍藏、离线规则 |
| state.gd | 原版数据兼容、进度读写、双份存档和恢复 |
| world.gd、companion.gd | 纸景、两只独立角色、持久物件、走动与可见动作 |
| watering.gd | 可中途退出的浇水活动，支持鼠标、键盘和触摸模拟 |
| art/ | 花园与小屋背景、素材来源 |
| check.gd | 原版回归、花园对照、实际窗口和打包资源检查 |
| pack.gd、Launcher.cs | Godot 资源包与 Windows 入口 |

## 运行与检查

在此目录运行项目内的 Godot 引擎。命令带上 -- --qa 时只写 qa/ 内的隔离目录。

```powershell
& '..\tools\godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe' --path . -- --qa
& '..\tools\godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script check.gd -- --qa --live-clock
& '..\tools\godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script pack.gd -- --staging
& '..\tools\godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe' --path . --main-pack 'qa\staging\Lingban.pck' --script check.gd -- --qa --live-clock
```

--staging 把打包结果放到 qa/staging/。正式输出为上一级 builds/lingban-test-0.6/。打包器会在目的地已有 Lingban.pck 时停止。Windows 启动程序使用系统 .NET Framework 的编译器；运行目录还需同版官方 Godot 运行时与许可文件。检查结果需要同时核对退出码、失败计数和日志中是否出现 SCRIPT ERROR／ERROR，不能只看 passed。完整记录见项目 reports/。

## 数据与来源

用户的原始 PRD、V0.2 任务书、已选择的 B 方向，以及继续授权为 A 级一手需求，2026-11-12 查阅。源码与本机检查为 A 级一手观察，获取日期 2026-11-12，仅证明当前环境下的行为。物件回忆与六页限制为工作者提出的待试玩假设。小念头仍读取最近保留的花园记录；本轮没有扩大成完整长期人格模型。背景素材沿用 art/README.md 的生成记录，无新增外部依赖或联网服务。

## 记录

项目《工作日志.md》与 reports/ 位于本目录上一级；本轮范围、交付自检与周报在那里维护。
