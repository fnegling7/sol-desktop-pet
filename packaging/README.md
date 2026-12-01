# 构建 Sol 桌宠的 Windows 安装程序

本目录包含 v1.15.4 安装器、启动器和首次运行时生成本机配置的源码。要直接安装桌宠，请从 [Releases](https://github.com/fnegling7/sol-desktop-pet/releases) 下载 Windows 安装程序和动作数据。

打包需要 64 位 Windows、系统自带的 Windows PowerShell 5.1，以及与 v1.15.4 对应的原始桌宠目录（含 `assets`、`code`、`Codex联动` 和 `licenses`）。已编译的引擎和动画素材随发行版提供。

在仓库根目录打开 Windows PowerShell，按实际位置调整这三个路径。

```powershell
.\packaging\Build-Release.ps1 -PetDirectory ".\GPT娘桌宠" -OutputDirectory ".\release" -WorkDirectory ".\build"
```

输出目录包含 Windows 安装程序、动作过渡数据文件和 `SHA256SUMS.txt`。
