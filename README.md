# 语镜 · Yujing

在 Mac 上按 **⇧⌘X**，框选一块屏幕。语镜会把识别出的每段原文标在截图中的对应位置，点击标注或侧栏条目可以相互定位。

**[下载 macOS 安装盘](https://github.com/BadTaste-Zzzz/Yujing-macOS/releases/download/v1.1/Yujing-1.1.dmg)** · [查看版本说明](https://github.com/BadTaste-Zzzz/Yujing-macOS/releases/tag/v1.1)

适用于 macOS 12 及以上版本，支持 Apple 芯片及 Intel。安装盘使用密码保护，请向分享人索取密码。安装时无需 Python、Xcode 或 API 配置。

![七种语言的语种标注示例](Examples/preview.png)

## 第一次使用

1. 打开下载的 `Yujing-1.1.dmg`，输入分享人私下发给你的密码。双击里面的 `.pkg`，按提示安装。
2. 按 **⌘ 空格** 搜索「语镜」。也可在访达按 **⇧⌘H**，打开个人目录下的「应用程序」。
3. 点击「框选截图」，按系统提示允许屏幕录制。若系统要求重开应用，请重新打开后再次截图。
4. 首次截图会先显示选区。确认可以外发截图，才选择「确认允许，启用云端」。不确定时选「仅在本机识别」。

应用会记住选择，可在窗口底部更改。按 Esc 取消框选，关闭窗口后仍可使用快捷键，按 ⌘Q 退出。

安装包未经 Apple Developer ID 签名和公证。受管理的 Mac 可能会限制安装或录屏，请向所在组织的 IT 部门确认。

## 识别和隐私

- **本机识别**使用 Apple Vision 和 Natural Language，处理过程在 Mac 上完成。支持的语言取决于系统版本。
- **云端识别**会把当前及今后每次框选的图片发往硅基流动，使用 `deepseek-ai/DeepSeek-V4.1-Flash` 识别原文与语种，并用 Vision 校准位置。请求会使用内置密钥的额度。网络连接异常时，本次会尝试改用本机识别。
- 应用读取选区后会清理临时截图。云端模式下请勿框选敏感内容。解密后的安装包和应用都包含可提取的密钥，请勿转发或公开上传。
- 小字、复杂排版和短词可能导致漏识或误判。可放大截图、隐藏标注对照原图，或单独框选有疑问的区域。

## 从源码构建

在安装了 macOS 26 SDK 和 Swift 编译器的 Mac 上，使用 zsh 在项目根目录运行以下命令。命令会提示输入你自己的硅基流动密钥，输入时不回显。

```zsh
read -rs 'SILICONFLOW_API_KEY?硅基流动 API Key > '
echo
export SILICONFLOW_API_KEY
./build.sh
unset SILICONFLOW_API_KEY
```

输出位于 `.build/Yujing-1.1.pkg`。脚本会构建双架构应用并进行本地临时签名。**生成的 PKG 未加密，包含构建时提供的密钥。**

运行 `./test.sh` 可离线检查样图的 7 种语言、10 段原文及标注位置。不同系统的 Vision 模型可能给出不同结果。另有 [三张复杂排版样图](Examples) 和 [逐段答案](Examples/答案与原文.md) 供手动测试。
