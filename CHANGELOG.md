# Changelog

## Unreleased — reliability hardening

Four bugs were found and fixed in `wuying-guardian.sh` during a code review
and a live end-to-end test of the "short idle test" procedure from the
README (run on macOS 26.3.1). None were caught by reading the code alone —
the most serious one only surfaced by actually running the trigger path
against a live system.

### 1. `/bin/touch` does not exist on macOS 26 (found via live testing)

**Severity: high. Found by running the code, not by reading it.**

The script calls system binaries by absolute path throughout (`/bin/rm`,
`/bin/cat`, `/bin/date`, `/usr/bin/sed`, `/usr/bin/osascript`, ...) instead
of relying on `$PATH`, since it runs unattended under `launchd`. This is the
right instinct, but the path for `touch` was wrong for current macOS:

    /usr/sbin/wuying-guardian.sh:98: no such file or directory: /bin/touch

On macOS 26, `touch` only exists at `/usr/bin/touch` — `/bin/touch` is gone.
`ls -la /bin/touch` confirms the file is simply absent; every other
hardcoded path in the script (`/bin/rm`, `/bin/cat`, `/bin/date`,
`/usr/bin/*`, `/usr/sbin/ioreg`) was still present and correct.

Because `/bin/touch "$TRIGGER_FILE"` failed silently under `set -u`
(a failed external command doesn't trigger `set -e`, which this script
doesn't use anyway), `TRIGGER_FILE` was **never actually created**. That
broke the "ask Wuying to quit only once per continuous idle period" guard
(`if [[ -e "$TRIGGER_FILE" ]]; then exit 0; fi`). Live test evidence, with
the bug still present, `IDLE_LIMIT_SECONDS=10`:

    10:28:15  Idle for 10s; requested Wuying client quit.
    10:28:16  Idle for 11s; requested Wuying client quit.
    10:28:18  Idle for 13s; requested Wuying client quit.
    10:28:19  Idle for 14s; requested Wuying client quit.

Instead of firing once, the quit request re-fired on every ~15-second poll
for as long as the Mac stayed idle — repeatedly re-triggering Wuying's own
exit-countdown dialog. In the worst case that could keep resetting the
countdown and prevent it from ever completing, defeating the entire purpose
of the tool.

**Fix:** `/bin/touch` → `/usr/bin/touch`. Re-tested after the fix — single
trigger, then a correct re-arm when activity resumed:

    10:30:48  Idle for 10s; requested Wuying client quit.
    10:30:51  User activity detected; Guardian re-armed.

### 2. Failed quit requests were never retried

**Severity: high.**

`TRIGGER_FILE` was touched *before* the `osascript ... to quit` call, and
the "trigger once" guard only checks whether the file exists, not whether
the quit actually succeeded. If the AppleScript call ever errored (Automation
permission not yet granted, AppleEvent timeout, Wuying briefly unresponsive),
the error was logged but Guardian would never retry for the rest of that
idle period — the user would have to generate activity and go idle again
before another attempt was made. This silently defeats the tool's purpose
with only a log line as evidence.

**Fix:** `TRIGGER_FILE` is now only created after a successful `osascript`
call; a failure logs an error and leaves the trigger unset so the next
15-second poll retries automatically.

### 3. Silent failures in the "is Wuying running" check

**Severity: medium.**

`osascript -e '... is running' 2>/dev/null` discarded stderr, so a genuine
AppleScript error (e.g. missing Automation permission for the LaunchAgent)
was indistinguishable from "Wuying just isn't running" — both fell through
to a silent `exit 0` with no log entry, unlike the `ioreg` idle-read failure
a few lines above, which does log an `ERROR:` line.

**Fix:** capture the exit status and stderr separately; a non-zero exit now
logs `ERROR: Could not determine if Wuying is running: <detail>`.

### 4. Corrupt pause file was logged as "expired"

**Severity: low, cosmetic.**

If `pause-until` existed but contained anything other than a plain integer
(empty, garbage, a partial write), the cleanup path logged
`"Pause expired; monitoring resumed."` — indistinguishable from a normal,
successful pause expiry, which would obscure real corruption if you were
debugging from the log alone.

**Fix:** invalid content now logs
`"Pause file contained invalid data; removing and resuming monitoring."`
instead.

---

Fixed in `wuying-guardian.sh`. No changes needed to `wuying-guardian-control`,
`install.sh`, or `uninstall.sh`.
