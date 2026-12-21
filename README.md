# AnyTimezone

在 Mac 菜单栏并排查看多个地区的日期和时间。点开时钟，就能翻月、查星期几，或对照中国放假调休和美国联邦假日安排。

A native macOS menu bar clock with per-region dates, an offline calendar, and optional Chinese and US holiday markers. Supports Apple silicon and Intel Macs.

[下载 v1.1.0 通用版 DMG](https://github.com/jeanffee/AnyTimezone/releases/download/v1.1.0/AnyTimezone-1.1.0-universal.dmg) · [版本说明](https://github.com/jeanffee/AnyTimezone/releases/tag/v1.1.0) · [月历与节假日](#月历与节假日) · [从源码构建](#从源码构建) · [MIT 许可](LICENSE)

<img src="Screenshots/MenuBar.png" alt="菜单栏并排显示美西和北京各自的日期与时间" width="241">

<p>
  <img src="Screenshots/WorldClocks.png" alt="浅色模式下的世界时钟、月历和下一个假日" width="344">
  <img src="Screenshots/WorldClocksDark.png" alt="深色模式下的世界时钟、月历和下一个假日" width="344">
</p>

## 安装与升级

1. 从 [Releases](https://github.com/jeanffee/AnyTimezone/releases) 下载通用版 DMG。需要 macOS 13 或更高版本。升级前请先右键点菜单栏时钟，选择「退出 AnyTimezone」。
2. 打开 DMG，把 AnyTimezone 拖到右侧的「应用程序」文件夹。升级时选择替换旧版，已有地区、顺序和显示格式会保留。拷贝完成后推出磁盘映像。
3. 从「应用程序」打开 AnyTimezone。在屏幕右上角查看时钟。应用不显示 Dock 图标，再次打开应用可进入设置。

目前提供的测试版使用本地临时签名，未经 Apple 公证。如果系统提示无法验证开发者，请先确认文件来源和完整性，再参考 [Apple 的说明](https://support.apple.com/zh-cn/102445)。如果系统报告文件已损坏或包含恶意软件，请停止安装。

需要校验安装包时，将 [SHA-256 校验文件](https://github.com/jeanffee/AnyTimezone/releases/download/v1.1.0/AnyTimezone-1.1.0-universal.dmg.sha256) 和 DMG 放在同一目录，在该目录执行以下命令。

```sh
shasum -a 256 -c AnyTimezone-1.1.0-universal.dmg.sha256
```

## 月历与节假日

单击菜单栏时钟，月历会出现在地区列表下方。用左右箭头切换月份，选中日期查看星期和节日名称，点「今天」返回当天。两国在同一天过节时，日历会并列显示两个圆点，选中后能看到两个节名。

| 日历标记 | 含义 |
| --- | --- |
| 红点 | 中国大陆放假日期，含调休形成的连休 |
| 橙色「班」 | 中国大陆因调休需要上班的周末 |
| 蓝点 | 美国全国性联邦假日及常规补休日，补休日另有文字说明 |

**日历设置**在面板底部，也可右键点菜单栏时钟打开。月历和两国假日标记默认开启，三个开关可分别调整。每周默认从周一开始，可改为周日。「今天」默认跟随列表中的第一个时钟，也可指定其他已添加的地区或跟随 Mac 系统时区。假日按各国当地的日历日期标注。

<img src="Screenshots/CalendarSettings.png" alt="日历设置中的月历开关、今天的时区、每周起始日和两国假日开关" width="748">

中国的放假与补班数据来自国务院办公厅公布的 [2025 年](https://www.forestry.gov.cn/c/www/szxx/594663.jhtml)、[2026 年](https://www.beijing.gov.cn/zhengce/zhengcefagui/202511/t20251104_4258873.html) 和 [2027 年](https://gaj.wuhan.gov.cn/jmzx/gwyxx/202611/t20261106_2875651.html) 安排。数据随应用提供，其他年份暂未收录。美国按 [联邦人事管理局（OPM）](https://www.opm.gov/policy-data-oversight/pay-leave/federal-holidays/) 的常规周一至周五工作制计算，不含州假日、临时放假或雇主自行安排的假期。

## 查看世界时钟

首次启动显示美国西海岸和北京。美西采用 `America/Los_Angeles`，随夏令时自动调整。北京使用 `Asia/Shanghai`。需要随 Mac 的系统时区变化时，可在「添加地区」里选择「本地」。

- **悬停**展开全部时钟，移开后自动收起。单击可以让面板保持展开，点击其他位置关闭。
- **单击地区**复制当地日期、时间和 UTC 偏移量。面板的相对时差和「明天」「昨天」以这台 Mac 的系统时区为基准。
- **编辑时钟**支持按中英文城市名、国家和时区名搜索。拖动调整顺序，左下角设置常驻数量。空间不足时，点开面板仍可查看全部地区。
- **右键菜单栏时钟**可进入地区、显示和日历设置，或退出应用。登录启动默认关闭。

<img src="Screenshots/Regions.png" alt="地区管理与菜单栏预览" width="748">

## 显示设置

| 需求 | 设置方法 |
| --- | --- |
| 两地经常跨天 | 选「日期在前」和 24 小时制，可同时显示星期 |
| 菜单栏空间有限 | 选「上下两行」，日期在上，时间在下。还可以点铅笔单独隐藏某个地区的日期 |
| 同一国家多个地区 | 用「名称」或「时区缩写」区分，也可分别命名为「美西」「美东」 |
| 显示完整年月日 | 日期格式选「自定义」，输入 `yyyy年M月d日` 或 `yyyy.MM.dd` |
| 只看时间 | 选「隐藏日期」并取消勾选「显示星期」 |

自定义日期支持 `yyyy`、`yy`、`MMM`、`MM`、`M`、`dd`、`d`、`EEE`、`EEEE` 和常用分隔符，最长 22 个字符。格式无效时暂用 `MM/dd`。12 小时制包含 AM/PM。

<img src="Screenshots/Appearance.png" alt="排列、标识、分隔符、日期、秒数和字号设置" width="748">

## 从源码构建

使用带 Swift 5.9 或更新版本的 Xcode 工具链。应用没有第三方运行时依赖。可直接用 Xcode 打开 `Package.swift`，也可以在项目根目录运行以下命令。

```sh
swift test -c release
./Scripts/build.sh
open build/AnyTimezone.app
```

界面测试需要已登录图形桌面的 Mac，会短暂创建临时菜单栏时钟。测试使用独立的偏好设置。

- `./Scripts/build.sh --universal` 分别编译并合并 arm64 和 x86_64 两种架构。
- `./Scripts/package.sh` 生成通用版应用、DMG 和校验文件。打包需要 Python 3.11 或更新版本，脚本会在 `.build/dmg-tools` 中安装 [dmgbuild](https://pypi.org/project/dmgbuild/)。输出位于 `build/`。

## 数据与许可

应用离线工作。地区目录和夏令时规则来自 macOS 提供的 [IANA 时区数据](https://data.iana.org/time-zones/tz-link.html)。设置保存在本机的 `app.anytimezone.menubar` 偏好域。

AnyTimezone 采用 [MIT 许可证](LICENSE)。菜单栏世界时钟的交互参考了 Jason Huber 的 [Vremena](https://github.com/jasonhuber/vremena)。原作者的版权及完整 MIT 许可见 [ThirdPartyNotices.txt](Resources/ThirdPartyNotices.txt)。构建脚本将两份声明一并放入应用的 `Contents/Resources` 目录。
