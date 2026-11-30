# 开鸿工具箱（KaihongToolbox）

[![Version](https://img.shields.io/badge/version-v1.0.3-blue.svg)](https://github.com/Positive2007/Kaihong-Toolbox/releases)
[![Platform](https://img.shields.io/badge/platform-KaihongOS%20x86%206.1-orange.svg)](https://www.kaihongos.cn/)
[![API](https://img.shields.io/badge/API-23%2B-green.svg)](https://gitee.com/openharmony)
[![License](https://img.shields.io/badge/license-MIT-lightgrey.svg)](LICENSE)

一个**纯本地、零权限、完全离线**的小工具集合，为 KaihongOS 桌面版 x86 / OpenHarmony 6.1（系统 API 23）打造。所有计算都在应用内完成，不联网、不上传、不需要敏感权限，装上即用。

> 设计取舍：借鉴了浏览器项目里「CSV 导入在真机上始终读不到文件」的教训——这个工具箱**不碰文件系统选择器、不碰 Web 组件、不碰跨应用授权**，所有输入输出都在应用内的文本框与剪贴板之间完成。这是它能「真能用」的根本原因。

## 功能清单（32 个工具，5 大分类）

### 文本处理（13）
大小写转换、全角半角转换、文本统计、行处理、空白处理、文本反转、查找替换、文本对齐填充、按长度切分、文本重复、ROT13、摩尔斯电码、词频统计。

### 编码哈希（5）
Base64 编解码、URL 编解码、HTML 实体编解码、Unicode 转义、哈希计算（MD5 / SHA-256 / SHA-512，本地计算）。

### 格式换算（8）
进制转换（BigInt 大数）、单位换算（含市制单位）、时间戳转换、当前时间戳、日期差值、颜色转换（HEX/RGB/HSL）、科学计算器（递归下降解析，不用 eval）、数字转中文金额。

### 随机生成（5）
UUID v4、强密码生成、密码强度检测、随机数生成、随机十六进制串。

### 开发工具（1）
JSON 格式化 / 压缩 / 校验，缩进可调。

界面会自动按工具元数据生成控件：左侧选分类 → 点具体工具 → 填输入 → 点「执行」→ 点「复制结果」。支持搜索工具、收藏常用工具（☆）、以及「结果转输入」做链式处理。

## 下载与安装

从 [Releases](https://github.com/Positive2007/Kaihong-Toolbox/releases) 下载签名 HAP：

- `KaihongToolbox_v1.0.3_normal_signed.hap` — 最新，工具箱造型新图标
- `KaihongToolbox_v1.0.2_normal_signed.hap` — 补齐主页启动入口后的首个可用版本

传到开鸿设备后用系统包安装器打开 `.hap` 安装，桌面会出现独立的「开鸿工具箱」入口。`prebuilt/` 目录内也附有两份 HAP。

```bash
bm install -p KaihongToolbox_v1.0.3_normal_signed.hap
```

- bundleName：`com.positive2007.toolbox`
- compatibleSdkVersion / minAPIVersion：23
- 签名 profile：普通三方应用（`normal` + `hos_normal_app` + `os_integration`）
- 版本：v1.0.3（versionCode 1000003）

## 从源码构建

环境：DevEco Studio 6.x、OpenHarmony SDK（API 23+，compileSdk 26）。

1. 克隆仓库，用 DevEco Studio 打开。
2. 新建 `local.properties`，写入 `sdk.dir=<你的 SDK 根目录>`。
3. 在 `build-profile.json5` 中把 `signingConfigs` 的证书 / profile / 密钥库路径和密码改成自己机器自动签名生成的值（当前文件里是占位符）。
4. 构建：`Build > Build Hap(s) / APP(s) > Build Hap(s)`。

`sign/` 目录保留了两套 profile：

- `toolbox_normal.p7b` + `toolbox_profile_normal.json`：当前使用的普通三方应用 profile
- `toolbox.p7b` / `profile.json` / `browser_profile.json` / `resign.sh`：旧的系统应用 profile 与重签脚本，仅作历史备份

注意：OpenHarmony 安装时会校验 `app.json5` 的 bundleName 必须与 p7b profile 的 `bundle-info.bundle-name` 一致。改包名必须重新签发 profile。

## 工程结构

```
AppScope/                          应用级配置与资源（名称、图标）
entry/src/main/ets/
  entryability/EntryAbility.ets    UIAbility 入口（含 skills 主页声明）
  model/ToolDefs.ets               32 个工具的元数据定义（分类/参数/描述）
  utils/TextTools.ets              文本与编码工具函数
  utils/NumberTools.ets            数值换算与生成工具函数
  utils/ToolExecutor.ets           动作分派器
  pages/Index.ets                  分类侧栏 + 工具列表 + 通用工作区 UI
sign/                              profile 模板、已签 profile、重签说明
prebuilt/                          v1.0.2 / v1.0.3 签名 HAP
```

## 刻意避开的 capability

- 文件选择器 / 沙箱外文件读取
- Web 组件 / 网页渲染
- 网络、媒体、剪贴板读取权限（`requestPermissions: []`）
- `system_core` 等特殊权限

只用纯字符串 / 数字计算 + 剪贴板**写入** + 本地哈希与随机数。这是它能一次编译通过、装上真能用的原因。

## 新增工具的方法

1. 在 `utils/TextTools.ets` 或 `utils/NumberTools.ets` 写一个纯函数
2. 在 `model/ToolDefs.ets` 的 `allTools()` 里 `list.push({...})` 登记元数据
3. 在 `utils/ToolExecutor.ets` 的 `executeTool()` 里加一个 `if (action === 'xxx')` 分派
4. 真编译验证

界面会自动生成对应控件，不用改 UI 代码。

## 许可证

MIT，见 [LICENSE](LICENSE)。
