# PER-12: Newer service manager?

**Question.** Do newer Kindles (PW4 generation) use a different service manager than upstart — e.g. init.d (`/etc/init.d/framework start`)?

**Answer.** No. PW4 and every generation after it still run upstart, with jobs in `/etc/upstart/` controlled by `initctl`. `/etc/init.d/framework` is the legacy SysV path from firmware 3.x/4.x (Kindle 3/Kindle 4 era) — older than this repo's Kindle 5th-gen floor. **No code change needed.**

## Evidence

| Claim | Source |
|---|---|
| Framework control matrix: K3 (fw 3.x) and K4 (fw 4.x) use SysV `/etc/init.d/framework`; K5/PW1 (fw 5.x) use upstart `initctl` | [kinduino troubleshooting doc](https://github.com/best-effort-labs/kinduino/blob/main/docs/troubleshooting.md) |
| "I think everything had moved to Upstart by this point, try start/stop framework" — no `/etc/init.d/framework` on Kindle 5 linux; answered by a MobileRead member owning K5, KT2–4, KV, PW2–5 | [MobileRead thread](https://www.mobileread.com/forums/showthread.php?t=345948) |
| "stop framework / start framework (upstart) instead of /etc/init.d/framework, which doesn't exist on 5.x" (PW3 dashboard project) | [kindle-dash-pw3](https://github.com/pusi77/kindle-dash-pw3) |
| PW5 (11th gen, fw 5.16.2.1.1) filesystem listing shows upstart jobs in `/etc/upstart/` (`btmanagerd.conf`, `acsbtfd.conf`, ...); "The Kindles use an old version of Upstart (0.6.6) as the init system" | [Reverse engineering Bluetooth on Kindle eReaders](https://sighery.com/posts/reverse-engineering-bluetooth-on-kindle-ereaders/) |
| PW6 (12th gen, 2024): service installed by copying job to `/etc/upstart/tailscaled.conf`, then `initctl reload-configuration` + `initctl start` — same mechanism as this repo, verified to survive cold reboot | [kindle-pw6-tailscale](https://github.com/zackify/kindle-pw6-tailscale) |
| KOA3 (Oasis, 2019): persistence via upstart job at `/etc/upstart/prevent_sleep.conf` | [r/kindlejailbreak](https://www.reddit.com/r/kindlejailbreak/comments/1tp9ouo/turned_my_kindle_oasis_koa3_into_an_alwayson) |
| PW4 (serial G000, fw 5.10) owner browsing `/etc/upstart/` contents | [MobileRead (via mirrored index)](https://breaststrokes4.rssing.com/chan-3557715/all_p142.html) |

## What the repo does today

`bin/enable.sh` guards on `[ -d /etc/upstart ]` (exits "device too old" otherwise), copies `onlinescreensaver.conf` there, runs `initctl reload configuration`, `start onlinescreensaver`, and verifies with `initctl status`. `bin/disable.sh` stops the job and removes the conf. That is exactly the mechanism still current on PW4 through PW6.

Community scripts that must span pre-5.x devices fork on this same check (`[ -d /etc/upstart ] && INIT_TYPE="upstart" || INIT_TYPE="sysv"`, e.g. [ReKindle](https://github.com/ReKindleOS/ReKindle/blob/main/kindle/ReKindleStop.sh)). This repo declares a 5th-gen floor, so the SysV branch is out of scope by design — the existing guard already covers it.

## Conclusion

The enabling/disabling path (`/etc/upstart` + `initctl`) is the current one for all supported devices, 5th gen through PW6. Research shows no change is needed; code untouched.
