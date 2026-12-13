# 内部包与许可台账 · 2026-12-14

构建来自 b443421，未混入资料库、脚本测试或运行存档。仅供委托人本机评估。

## 发行文件及构建工具

|名称|字节|SHA-256|
|---|---:|---|
|Lingban-Windows-0.11-internal.zip|105266731|19e396c9030440b44d40607bc58de5fbdb9314ca3bb5132a3d0f86a5afbd628a|
|GODOT-LICENSES.txt|98457|99b4c5b3ed38c5d9693734ef1ee771fe3b832c30333e6f6ee648e7c8acccd224|
|Lingban.exe|6144|cdc0b69836c85740caa2c3fbb21144d92508b05a9bb905f808d55869afd5992d|
|Lingban.pck|17957168|c68c9c58e4fe863a999569cfc03b777e3f9f1e566e3438905277ebc6e7a290ea|
|PLAY.txt|1671|b850792e39de1b33535e81ba5472162e4169b55b9c8024ac2ee4726f46304552|
|LingbanRuntime.exe|180858888|ab1824f85bfd8e0e4128182c000c4003a3e042245b2967848d089b2a04b22424|
|Godot_v4.7.2-stable_win64.exe|180858888|ab1824f85bfd8e0e4128182c000c4003a3e042245b2967848d089b2a04b22424|
|Godot_v4.7.2-stable_win64_console.exe|198152|c8f0a6bc45a19b33541501e57f6f7cd972ab18453743266339d495cbbe846643|
|csc.exe|2569576|eca02e6b15cde93009a59a3d129d5a77fb5008f2e1cf62cf573b6737c747ecc3|
|Lingban-Windows-0.10.zip|101100117|5e4ecd746ebb020c940afb2cf42ca8c8156f9819995ed60477a38f8d68db8c4c|

系统 Windows-11-10.0.26300-SP0。Godot 4.7.2 官方 Windows 程序照原样纳入 bin，许可及第三方声明见同包 GODOT-LICENSES.txt，C# 编译器与控制台仅用于构建。启动器来自本工程 game/Launcher.cs。Windows 系统字体只调用、不打包。音效为 chimes.gd 合成，无音源采样或外来插件。

## 资源包输入

由 pack.gd 显式枚举，另将 project.godot 转成 project.binary。哈希按干净副本构建输入。

|文件|来源和使用范围|SHA-256|
|---|---|---|
|harbor.gd|项目原代码及本次分支修改，内部验证|3ee659bd9a49f32818e12059cadc223c15aa780014f8f1a57496fdd9784cf06a|
|harbor_view.gd|项目原代码及本次分支修改，内部验证|e5b1a65adb825aa72be12d78b96a1f1057d593bfafd7ff7e1d6fee01f6668084|
|art/pier.png|2026-12-13 本轮内置 imagegen 生成，原图分帧或作底景，仅内部试用|96339d46edad7eaf50f5015870d13e44feb0a949846f675fd1a932219577b401|
|art/people.png|2026-12-13 本轮内置 imagegen 生成，原图分帧或作底景，仅内部试用|d16fa32fba695cc8699fb200331dda7ba6f488013a162dc21596957c092cd0fb|
|tide.gd|项目原代码及本次分支修改，内部验证|e61b64167517733fef7b1cf442b6fee09fd9f7357e828d33a6825397afd41d66|
|ferry.gd|项目原代码及本次分支修改，内部验证|0a305791c432397d40cbab7cb07d86c01596f4550899ff577e2ec03a87855bf9|
|art/tide.png|0.9 / 0.10 项目生成图集或底景，外发前复核|150fd0070fa45998edf49afe31151cfb74e6e20c59832bfbafb80bfd906a9ca3|
|island.gd|项目原代码及本次分支修改，内部验证|a22e536f0f0a8a818c8dc018ce421d7520e99953e604e95c9a2f158678b34904|
|duet.gd|项目原代码及本次分支修改，内部验证|200a03fc48277227d4a377cd3f316d6d9561c134e4f9b564b14556e79b7f80ce|
|art/mint.png|0.9 / 0.10 项目生成图集或底景，外发前复核|713951be00001e68df8fe3aa05dc7dd8ea1edfcbc00e96c155b9386d5ca7221b|
|art/atlas.png|0.9 / 0.10 项目生成图集或底景，外发前复核|e56dc9f67514a7caf0025e46124b081373f55f8b6f631507e9fb3a68201d3724|
|art/gifts.png|0.9 / 0.10 项目生成图集或底景，外发前复核|26fb981aacd4a83cf45eda7bd3cd35b3409ecbcd696ec0bc72808c0a40c8ede6|
|main.tscn|项目原代码及本次分支修改，内部验证|ddf25c3adf3d8ff9732652de3c60640d27ceafbfb5424f340060af01e75a0d85|
|main.gd|项目原代码及本次分支修改，内部验证|5756c5029dd565870d60c7768e001bb007b60f37210633bc8fbad01d4c8d2cd8|
|state.gd|项目原代码及本次分支修改，内部验证|32e8eac0a152ffb0dd40d67d4d4479f9bc3c5bd2296e322e4da59516c02c25c0|
|garden.gd|项目原代码及本次分支修改，内部验证|2ca94b9fe6678740c0e6fc3c17a5e923b05f669cb3b1c0c15f9c6fa440e71a08|
|world.gd|项目原代码及本次分支修改，内部验证|09647222c6c2df84c1c6304604a034ae8904c32a9be1fd9493f26101a14929c7|
|companion.gd|项目原代码及本次分支修改，内部验证|d5245154aea629b6316037f62647245abc4a4f89936dc42e679593e0cffbdebb|
|starlight.gd|项目原代码及本次分支修改，内部验证|a49aa1beeda0054e503b6346d52e8e4ee2fc5c73c4fbf0fa79cb9d88ff02ba4d|
|echo.gd|项目原代码及本次分支修改，内部验证|6190e460e5856402bfe286e9dc7a8f1cff40530948b14273af3b5c580d65478a|
|dusk.gd|项目原代码及本次分支修改，内部验证|2eeb5286c9c6b61036ba59a9604915efc0cda8640896112b07b79805e5a2695f|
|chimes.gd|项目原代码及本次分支修改，内部验证|c55f449cfd1c4f51187cbe0ba09763822be58485a419a73ec3364996745c89c5|
|journey.gd|项目原代码及本次分支修改，内部验证|0b6ff3885fb052f72aaeecde38174548d863d7763ea96ef136d0f30532e4be73|
|sprites.gd|项目原代码及本次分支修改，内部验证|a08c0fd88e4e8fac0bcfd24d87c39d81bfe151636a05f176335c9b0dba33b704|
|watering.gd|项目原代码及本次分支修改，内部验证|539486b3ec04eb41607775ee6271fef9419de724ec61a5f55d0fadfe163b6ae3|
|square.gd|项目原代码及本次分支修改，内部验证|41fb826bd6b96221318de081ce0b8805ce667e7b3fc5aafd6c75e084737e0656|
|art/home.png|旧版继承，商业再分发权待核|7842f95beece2e28ebc0a235009d5ebb5971acdc0e5445fb76f54d7c6807be0c|
|art/garden.png|旧版继承，商业再分发权待核|33c3fb2b7718c8bba26ed9ee630ac746943f170dec213fb12f08e486534e3f4c|
|art/square.webp|旧版继承，商业再分发权待核|31779cf662d33fbac47044ba884c3e47d957edaf21ade2418ea79cf28df133ee|
|art/sprites.png|旧版继承，商业再分发权待核|690734c724ccf2e4b4732697281c91b185c2b3e58524d77223d8d8f0075a255a|
|project.godot|项目原代码及本次分支修改，内部验证|f80ac7b64855b497fe3b75a4cf91977b7fd0fde29104f92fa469678405dfad3d|
|Launcher.cs|项目原代码及本次分支修改，内部验证|8a8b1f6e6c6c9aa5b83765116c808d862b17149f69cf87eb6a27205e96493618|

资料为 A 级本地一手构建证据。图片权属和外发条款另核，未将项目内已有文件视为商用许可。以此阻断公开发行。
