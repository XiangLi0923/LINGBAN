# 开工前只读记录

2026-12-13 本地只读核对，A 级 Git 与实际文件。LINGBAN main cbd204f，lingban-island feature/living-island f0bfc1d，lingban-tide feature/tide 27c8dd0，均无未提交改动。后者在公开参照基础上增加岛屿主界面、合奏、雾渡和四张图集，格式仍为 7，4.7.2 Windows，启动器指定同目录存档。以此隔离，保留旧测试和启动器。

```text
 game/Launcher.cs      |   2 +-
 game/art/atlas.png    | Bin 0 -> 2994639 bytes
 game/art/gifts.png    | Bin 0 -> 2232609 bytes
 game/art/mint.png     | Bin 0 -> 2224282 bytes
 game/art/tide.png     | Bin 0 -> 2266319 bytes
 game/check_album.gd   |  19 ++
 game/check_island.gd  | 129 +++++++++++
 game/check_restart.gd |  12 +-
 game/check_tide.gd    | 115 ++++++++++
 game/duet.gd          |  55 +++++
 game/echo.gd          |  43 +++-
 game/ferry.gd         | 186 +++++++++++++++
 game/island.gd        | 610 ++++++++++++++++++++++++++++++++++++++++++++++++++
 game/main.gd          |  17 +-
 game/pack.gd          |   4 +-
 game/project.godot    |   4 +-
 game/state.gd         |   4 +
 game/tide.gd          | 131 +++++++++++
 18 files changed, 1315 insertions(+), 16 deletions(-)
```
