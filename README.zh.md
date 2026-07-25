# Wuying Guardian v2.1 Simple（无影看守 v2.1 简化版）

[English](README.md)

一个非常小的 macOS LaunchAgent（后台服务），在 Mac 闲置一段时间后，
自动请求 [无影](https://wuying.aliyun.com/)（Wuying）远程桌面客户端退出，
这样阿里云自带的"断连后休眠"策略就能让云电脑进入休眠，从而停止计费。

## 精确行为

本版本只遵循一条规则：

    Mac 闲置 30 分钟
        -> 请求无影客户端退出
        -> 无影自身弹出官方的退出倒计时
        -> 如果没有人取消，无影退出
        -> 已有的"断连 5 分钟后休眠"策略让云电脑休眠

本版本**没有**：

- 29 分钟时的预警；
- 独立的 Guardian 通知；
- 锁屏触发；
- 显示器关闭时的特殊处理。

你的 Mac 设置 `sleep 0` 意味着 Mac 本机不会休眠。`displaysleep 15`
只是关闭显示器，并不会停止 Guardian 的运行。

## 安装或升级

克隆或下载本仓库，打开终端，执行：

    cd Wuying-Guardian
    chmod +x install.sh uninstall.sh wuying-guardian.sh wuying-guardian-control
    ./install.sh

安装脚本会替换旧版本，并清除旧版本遗留的预警状态文件。

## 查看状态

    "$HOME/.local/bin/wuying-guardian-control" status

## 直接测试无影退出对话框

    "$HOME/.local/bin/wuying-guardian-control" quit-now

## 短时闲置测试

已安装的服务默认阈值仍为 30 分钟。若想单独测试闲置检测逻辑，先临时停止已安装的服务：

    launchctl bootout "gui/$(id -u)/com.alan.wuying-guardian"

然后执行：

    rm -f "$HOME/Library/Application Support/WuyingGuardian/quit-triggered"

    for i in {1..15}; do
      IDLE_LIMIT_SECONDS=10 \
      "$HOME/Library/Application Support/WuyingGuardian/wuying-guardian.sh"
      sleep 1
    done

测试期间请勿触碰键盘或鼠标 10 秒钟。无影应当只弹出一次退出倒计时。

测试完成后重新启动已安装的服务：

    launchctl bootstrap \
      "gui/$(id -u)" \
      "$HOME/Library/LaunchAgents/com.alan.wuying-guardian.plist"

    launchctl kickstart -k \
      "gui/$(id -u)/com.alan.wuying-guardian"

## 临时暂停

暂停 2 小时：

    "$HOME/.local/bin/wuying-guardian-control" pause 2h

恢复监控：

    "$HOME/.local/bin/wuying-guardian-control" resume

## 查看日志

    "$HOME/.local/bin/wuying-guardian-control" log

## 卸载

    ./uninstall.sh

## 兼容性说明

`wuying-guardian.sh` 有意使用系统二进制文件的**绝对路径**
（`/bin/...`、`/usr/bin/...`、`/usr/sbin/...`），而不是依赖 `$PATH`，
因为它是由 `launchd` 在无人值守的情况下运行的。在 **macOS 26** 上，
`/bin/touch` 已经不存在了——只剩 `/usr/bin/touch`。脚本已相应修正；
如果你 fork 了仍调用 `/bin/touch` 的旧版本，请查看
[CHANGELOG.md](CHANGELOG.md) 了解修复内容及其重要性
（它曾悄无声息地破坏了"每个闲置周期只退出一次"这一保护逻辑）。

完整的修复清单参见 [CHANGELOG.md](CHANGELOG.md)。

## 许可证

[MIT](LICENSE)
