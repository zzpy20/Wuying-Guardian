# Wuying Guardian v2.1 Simple

[中文说明](README.zh.md)

A tiny macOS LaunchAgent that quits the [Wuying](https://wuying.aliyun.com/)
(无影) remote desktop client after the Mac has been idle for a while, so
Alibaba Cloud's own disconnect-to-sleep policy can put the cloud PC to sleep
and stop billing.

## Exact behaviour

This version follows one rule only:

    Mac idle for 30 minutes
        -> ask Wuying client to quit
        -> Wuying shows its own official exit countdown
        -> if nobody cancels, Wuying exits
        -> existing 5-minute disconnect-to-sleep policy sleeps the cloud PC

There is:

- no 29-minute warning;
- no separate Guardian notification;
- no lock-screen trigger;
- no special action when the display turns off.

Your Mac setting `sleep 0` means the Mac keeps running. `displaysleep 15`
only turns the monitor off and does not stop Guardian.

## Install or upgrade

Clone or download this repo, open Terminal, and run:

    cd Wuying-Guardian
    chmod +x install.sh uninstall.sh wuying-guardian.sh wuying-guardian-control
    ./install.sh

The installer replaces the older version and removes the old warning state file.

## Status

    "$HOME/.local/bin/wuying-guardian-control" status

## Direct test of the Wuying quit dialog

    "$HOME/.local/bin/wuying-guardian-control" quit-now

## Short idle test

The normal installed service remains set to 30 minutes. To test the idle
logic separately, temporarily stop the installed service:

    launchctl bootout "gui/$(id -u)/com.alan.wuying-guardian"

Then run:

    rm -f "$HOME/Library/Application Support/WuyingGuardian/quit-triggered"

    for i in {1..15}; do
      IDLE_LIMIT_SECONDS=10 \
      "$HOME/Library/Application Support/WuyingGuardian/wuying-guardian.sh"
      sleep 1
    done

Do not touch the keyboard or mouse for 10 seconds. Wuying should show its own
exit countdown once.

Restart the installed service afterwards:

    launchctl bootstrap \
      "gui/$(id -u)" \
      "$HOME/Library/LaunchAgents/com.alan.wuying-guardian.plist"

    launchctl kickstart -k \
      "gui/$(id -u)/com.alan.wuying-guardian"

## Optional pause

Pause for 2 hours:

    "$HOME/.local/bin/wuying-guardian-control" pause 2h

Resume:

    "$HOME/.local/bin/wuying-guardian-control" resume

## Log

    "$HOME/.local/bin/wuying-guardian-control" log

## Uninstall

    ./uninstall.sh

## Compatibility notes

`wuying-guardian.sh` calls system binaries by absolute path on purpose
(`/bin/...`, `/usr/bin/...`, `/usr/sbin/...`) instead of relying on `$PATH`,
since it runs unattended under `launchd`. On **macOS 26**, `/bin/touch` no
longer exists — only `/usr/bin/touch` does. The script has been updated
accordingly; if you forked an older copy that still calls `/bin/touch`, see
[CHANGELOG.md](CHANGELOG.md) for the fix and why it mattered (it silently
broke the "quit once per idle period" guard).

See [CHANGELOG.md](CHANGELOG.md) for the full list of fixes made while
hardening this script.

## License

[MIT](LICENSE)
