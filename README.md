# Cursor Overlay Demo / 鼠标悬浮挂件演示

![Cover](assets/cover.jpg)

A lightweight PowerShell + WPF desktop overlay demo for Windows.  
一个基于 PowerShell + WPF 的轻量级 Windows 桌面悬浮层演示项目。

[![Demo Video / 演示视频](assets/cover.jpg)](assets/demo.mp4)

[Watch the demo video / 点击观看演示视频](assets/demo.mp4)

## Overview / 项目简介

This project shows how to build a cursor-following desktop charm overlay on Windows with:

- Global hotkeys
- Multi-monitor adaptive positioning
- Breathing animation
- Custom PNG charm support
- Startup-friendly launcher scripts

这个项目演示了如何在 Windows 上做一个“跟随鼠标的桌面挂件悬浮层”，包含：

- 全局快捷键
- 多显示器自适应定位
- 呼吸动画
- 可替换 PNG 形象
- 适合开机启动的脚本入口

## Features / 功能特点

- `Ctrl + Alt + Space` to show or hide the overlay  
  `Ctrl + Alt + Space` 显示或隐藏挂件
- `Ctrl + Alt + Esc` to exit the demo  
  `Ctrl + Alt + Esc` 退出演示
- Per-monitor adaptive behavior for different resolutions and scaling  
  针对不同分辨率和缩放的多显示器自适应
- Supports a custom charm image at `assets/charm.png`  
  支持通过 `assets/charm.png` 替换自定义形象
- Includes launcher and startup helper scripts  
  内置启动脚本和开机启动辅助脚本

## Quick Start / 快速开始

### Option 1: Run with PowerShell / 用 PowerShell 启动

```powershell
powershell -ExecutionPolicy Bypass -File .\run_demo.ps1
```

### Option 2: Double-click launcher / 双击启动文件

Double-click:

```text
launch_clickor_demo.cmd
```

也可以直接双击：

```text
launch_clickor_demo.cmd
```

## Startup Scripts / 开机启动脚本

Install Windows Startup shortcut:

```powershell
powershell -ExecutionPolicy Bypass -File .\安装开机启动.ps1
```

Remove Windows Startup shortcut:

```powershell
powershell -ExecutionPolicy Bypass -File .\取消开机启动.ps1
```

安装开机启动：

```powershell
powershell -ExecutionPolicy Bypass -File .\安装开机启动.ps1
```

取消开机启动：

```powershell
powershell -ExecutionPolicy Bypass -File .\取消开机启动.ps1
```

## Replace the Charm Image / 替换挂件图片

Put your PNG file here:

```text
assets/charm.png
```

The overlay will load it automatically on next launch.  
推荐使用透明底 PNG，重启后自动生效。

More notes are available in:

```text
assets/README.md
```

## Project Structure / 目录结构

```text
.
├─ assets/
│  ├─ cover.jpg
│  ├─ demo.mp4
│  └─ README.md
├─ tests/
│  └─ Overlay.Core.Tests.ps1
├─ Overlay.Core.psm1
├─ run_demo.ps1
├─ run_demo_adaptive.ps1
├─ launch_clickor_demo.cmd
├─ 安装开机启动.ps1
└─ 取消开机启动.ps1
```

## Notes / 说明

- This is a demo project focused on the overlay effect itself.  
  这是一个以悬浮层效果演示为主的 demo 项目。
- It currently targets Windows and depends on PowerShell + WPF.  
  当前主要面向 Windows，依赖 PowerShell 和 WPF。
- A few debug files may exist locally during development, but they are not required for publishing.  
  开发过程中可能会生成一些调试文件，公开仓库时不需要上传。

## Roadmap / 后续可扩展方向

- System tray support / 系统托盘
- Timer reminders / 定时提醒
- Auto-rebuild on monitor changes / 显示器变化自动重建
- More animation styles / 更多动画风格
- Better packaging / 更完整的打包方式
