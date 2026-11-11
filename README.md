# 灵伴 0.3 · 叶间绘本

这是从 0.2 提交 9f59d61 建立的 work/v0.3-garden-days 工作树。Windows 试玩包位于上一级项目的 builds/lingban-test-0.3/，双击 Lingban.exe。先读随包的《开始试玩.txt》。

本轮沿用已经确认的叶间绘本方向，增加共同浇水、开花、留下小屋花笺和新一茬的循环。相处页能追问最近花园经历及实际行动原因。0.1 与 0.2 进度通过首次创建页只读带入。

## 工程入口

| 文件 | 负责的部分 |
|---|---|
| project.godot、main.tscn、main.gd | 启动、交互、手记、窄屏布局与游戏循环 |
| garden.gd | 意向、共同经历、发起方式、地块前后状态和离线规则 |
| state.gd | 原版数据兼容、进度读写、双份存档和恢复 |
| world.gd、companion.gd | 纸景、独立绘制的角色与物件、可见动作 |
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

--staging 把打包结果放到 qa/staging/。正式输出为上一级 builds/lingban-test-0.3/。打包器会在目的地已有 Lingban.pck 时停止。Windows 启动程序使用系统 .NET Framework 的编译器；运行目录还需同版官方 Godot 运行时与许可文件。完整记录见项目 reports/。
