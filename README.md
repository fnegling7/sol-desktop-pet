# Sol 桌宠

Sol 是一只白发短双马尾、穿绿白水手服的 Windows 桌宠。她会在桌面上走动，也可以待在屏幕边缘陪你工作。v1.15.4 收录 121 项动作和 159 段中文配音。

## 下载与安装

1. 在 [v1.15.4 发布页](https://github.com/fnegling7/sol-desktop-pet/releases/tag/v1.15.4) 或通过下方直达链接下载两个文件，放到同一文件夹。
   - [Windows 安装程序（347 MB）](https://github.com/fnegling7/sol-desktop-pet/releases/download/v1.15.4/Sol-1.15.4-Windows-Setup.exe) 内含主程序、姿势和配音。
   - [动作过渡数据（2.14 GB）](https://github.com/fnegling7/sol-desktop-pet/releases/download/v1.15.4/Sol-1.15.4-Transitions.bin) 包含完整过渡动画。请保留文件名。
2. 双击 `Sol-1.15.4-Windows-Setup.exe`，选择安装位置，点击 **安装**。安装程序会自动校验动作数据。安装目录约占 2.5 GB，下载文件和安装目录放在同一块盘时建议预留 5 GB。
3. 点击 **启动 Sol**。下次可以从开始菜单打开，也可以双击安装目录中的 `Sol.exe`。桌宠和配音可离线使用。

适用环境为 64 位 Windows 10 / 11，使用系统自带的 Windows PowerShell 5.1 和 .NET Framework。安装到个人可写目录即可。GitHub 自动生成的 **Source code** 压缩包只包含此仓库的发布源码和说明。

## 和 Sol 互动

- 拖动角色可以调整位置，右键打开菜单。动作库可以按编号点播，语音库可以试听中文台词并观看配套动作。
- 在工作模式中，单击 Sol 可以查看额度。气泡显示时再次点击会读语录，第三次点击会改变表情。
- 查看真实额度需要本机有可用的 Node.js 和已登录的 Codex CLI。桌宠启动时会查找它们。设置、额度缓存和自定义语录保存在当前用户的 `%LOCALAPPDATA%\SolDesktopPet\state`。
- 如果希望打开 Codex 时自动显示 Sol，可运行安装目录中的 `codex\Enable-Codex.cmd`。要关闭这项联动，运行 `codex\Disable-Codex.cmd`。

## 卸载

若已启用 Codex 联动，先运行 `codex\Disable-Codex.cmd`。从角色菜单退出 Sol，删除安装文件夹和开始菜单中的「Sol 桌宠」快捷方式即可卸载。若希望同时清除设置，可再删除 `%LOCALAPPDATA%\SolDesktopPet`。

## 制作与署名

角色形象设计参考：小叶子XIYZ  
美术和制作：喵了个猫了个咪了个猫  
[角色立绘和表情原项目](https://github.com/chen-006/meow-ai-arena)

桌宠使用 T7moris 的额度挂件代码，部分语录来自 MeteorNOX。安装目录中的 `licenses` 保留上游许可、美术出处和各动作的参考作者。[GPT 娘额度挂件](https://github.com/T7moris/GPT-Niang) · [语录来源](https://github.com/MeteorNOX/DeepSeek-Balance-Whale-Widget)

本项目为社区制作的桌宠。引擎以编译后的 `SolMotion1122.dll` 随安装包提供，桌宠脚本、菜单、动作台词和语音索引一并提供。
