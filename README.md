# 灵伴 0.5 · 叶间绘本

这是从 0.4 提交 507ada1 建立的 work/v0.5-little-wishes 工作树。Windows 试玩包位于上一级项目的 builds/lingban-test-0.5/，双击 Lingban.exe。先读随包的《开始试玩.txt》。

本轮增加根据真实经历提出的小念头、陪它去或只同意一次、下次再说，以及窗边落叶和小石收藏的摆出／收起。原来访、浇水、开花、花笺和下一茬继续保留。0.1—0.4 进度通过首次创建页只读带入。

## 工程入口

| 文件 | 负责的部分 |
|---|---|
| project.godot、main.tscn、main.gd | 启动、交互、手记、窄屏布局与游戏循环 |
| garden.gd | 意向、共同经历、居民来访、小念头与依据、地块前后状态和离线规则 |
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

--staging 把打包结果放到 qa/staging/。正式输出为上一级 builds/lingban-test-0.5/。打包器会在目的地已有 Lingban.pck 时停止。Windows 启动程序使用系统 .NET Framework 的编译器；运行目录还需同版官方 Godot 运行时与许可文件。检查结果需要同时核对退出码、失败计数和日志中是否出现 SCRIPT ERROR／ERROR，不能只看 passed。完整记录见项目 reports/。

## 数据与来源

用户的原始 PRD、V0.2 任务书、已选择的 B 方向，以及继续授权为 A 级一手需求。源码与本机检查为 A 级一手观察，获取日期 2026-11-11—12，仅证明当前环境下的行为。玩法取舍为工作者提出的待试玩假设。提议只读取最近保留的花园记录，首版两类收藏各一件。背景素材沿用 art/README.md 中的生成记录，无新增外部依赖或联网模型。
