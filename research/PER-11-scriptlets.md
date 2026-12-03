# PER-11: Scriptlet installs (newer jailbreaks / Kindles / firmware)

**Question.** KUAL used to be the way to run 'apps' on jailbroken Kindles. What now lets `.sh` scripts run directly when added to the documents folder — which jailbreak or firmware change made this possible? And without a KUAL menu, how do enable/disable/update get shown to the user?

**Answer.** It is not an Amazon firmware change. Modern jailbreaks (the `hdnext` stack: WinterBreak, Véra, and current LanguageBreak installs) set up the community **Universal Hotfix**, which bundles **sh_integration**. sh_integration registers an extractor and a launcher with the Kindle's app framework (`appreg.db`): any `.sh` file in `/mnt/us/documents` is indexed into the library **as if it were a book**, and tapping it runs it — via `su -c "sh -l <script>"`, i.e. as root — with stdout/stderr displayed on screen through FBink. KUAL is obsolete on this stack; the wiki says outright it "was formerly used to launch applications over scriptlets, but this is now obsolete and does not work". Without KUAL, enable/disable/update are shown as ordinary library items ("Scriptlets") next to the user's books.

## Evidence

| Claim | Source |
|---|---|
| Scriptlets: any `.sh` in `/mnt/us/documents` is indexed as a book and runs when clicked; `# Name:`, `# Author:`, `# Icon:`, `# UseHooks` (`on_install`/`on_remove`/`on_run`), `# DontUseFBInk` metadata; stdout/stderr piped to FBink by default | [Scriptlets — Kindle Modding Wiki](https://kindlemodding.org/kindle-dev/scriptlets.html) |
| "KUAL was formerly used to launch applications over scriptlets, but this is now obsolete and does not work"; modern post-jailbreak = KPM package manager + scriptlets | [Installing Homebrew — wiki](https://kindlemodding.org/jailbreaking/whats-next/installing-homebrew.html) |
| Universal Hotfix ships as one update file "installed after jailbreaking" containing: Universal Hotfix, **sh_integration** (".sh files ... show up in the library as if it were a book", run by clicking, output via fbink), KPM | [KindleModding/Hotfix README](https://github.com/KindleModding/Hotfix) |
| sh_integration is an extractor+launcher giving the Kindle the ability to run shell scripts directly from the library; v4.1.0 | [KindleModding/sh_integration](https://github.com/KindleModding/sh_integration) |
| Launcher source: scriptlet executed as `sh -l "<path>"` (or sourced + `on_run` with `# UseHooks`), wrapped in `su -c` (mkk/gandalf) so it runs as root; FBink output via `fbink -k; <script> 2>&1 | fbink -y 5 -r`; registered app `tech.hackerdude.shell_integration.launcher` launched through appmgrd | [sh_integration launcher/main.c](https://github.com/KindleModding/sh_integration/blob/master/launcher/main.c) |
| Hotfix repo tree: `src/kmc/hotfix/appreg_register_sh_integration.sql`, FBInk + gandalf binaries bundled | [KindleModding/Hotfix tree](https://github.com/KindleModding/Hotfix) |
| WinterBreak: released 2025-01-01 by Hackerdude (KindleModding), based on Mesquito; "ANY KINDLE (from the K5) on ANY FIRMWARE", later edited: "models on 5.18.x no longer work"; wiki: "does NOT work on firmware 5.18.1 and beyond" | [MobileRead thread](https://www.mobileread.com/forums/showthread.php?t=365372), [WinterBreak — wiki](https://kindlemodding.org/jailbreaking/WinterBreak) |
| Véra: jailbreak for firmwares up to 5.20.2.0.1 on KT5, PW5, KT6, PW6, CS, KS, KS2; released 2026; post-jailbreak flow = same "What's Next" (scriptlets, KPM, KOReader) | [Véra — wiki](https://kindlemodding.org/jailbreaking/Vera) |
| Jailbreak range by firmware: WatchThis (5.12.2.2 / 5.13.4–5.14.2), LanguageBreak (5.14.3–5.16.2.1.1), then WinterBreak/Véra | [Downgrading — wiki (jailbreak list)](https://kindlemodding.gitbook.io/kindlemodding/miscellaneous/downgrading-your-kindle-firmware), [LanguageBreak](https://github.com/notmarek/LanguageBreak) |
| Modern jailbreaks pre-install a package manager (KPM) and auto-block updates; "What's Next" pushes scriptlets as the homebrew mechanism | [What's Next — wiki](https://kindlemodding.org/jailbreaking/whats-next/) |
| Scriptlet-based screensaver for kindlehf devices (fw >= 5.16.3): runtime in `/mnt/us/extensions/custom-screensaver/`, scriptlet "Custom Screensaver.sh" in `/mnt/us/documents/`, user images in `/mnt/us/screensavers/`; installable via `;kpm install` or ZIP copy | [chengandre/kindle-custom-screensaver](https://github.com/chengandre/kindle-custom-screensaver) |
| KindleForge (GUI package manager) requires "AdBreak, WinterBreak, or LanguageBreak; Latest Universal Hotfix; 5.12.2.2+" — the hotfix spans the modern jailbreaks | [KindleTweaks/KindleForge](https://github.com/KindleTweaks/KindleForge) |

## Which jailbreaks / firmwares

| Jailbreak | Firmware range | Notes |
|---|---|---|
| WatchThis | 5.12.2.2 / 5.13.4–5.14.2 | Legacy-era, KUAL still works on these devices |
| LanguageBreak | 5.14.3–5.16.2.1.1 | Boundary case; Universal Hotfix available |
| WinterBreak | all models from K5, any firmware below 5.18.1 | `hdnext` stack; hotfix + scriptlets are the default post-install |
| Véra | up to 5.20.2.0.1 (KT5, PW5, KT6, PW6, CS, KS, KS2) | Current jailbreak for newest devices; same post-install |

The scriptlet mechanism is orthogonal to which exploit opened the device: what matters is the Universal Hotfix (sh_integration) being installed. It supports both `armel` and `armhf` Kindles. Scriptlet-based screensaver hacks are the newer-generation part (e.g. kindle-custom-screensaver needs >= 5.16.3 kindlehf devices), because they replace linkss, not because scriptlets need it.

## What the repo does today

The install is a KUAL extension: repo root `config.xml` + `menu.json` copied to `/mnt/us/extensions/onlinescreensaver/`. `menu.json` defines the on-device UI — items *Uninstall*, *Update now*, *Enable auto-download*, *Disable auto-download*, with `"if"` conditions on `/etc/upstart/onlinescreensaver.conf` hiding the inapplicable one. The scripts themselves (`bin/*.sh`) never touch KUAL: enable/disable manage the upstart job (current mechanism on every supported device, see `research/PER-12-service-manager.md`), update fetches via curl and drops the image into `SCREENSAVERFOLDER` (linkss by default), scheduling rides lipc wake events. Nothing in `bin/` requires KUAL to function — KUAL only provides the menu.

## Design: two installation options

Payload stays identical in both: `/mnt/us/extensions/onlinescreensaver/` (plain userstore files; nothing requires KUAL or MRPI to write there).

1. **KUAL (legacy devices).** As today: extension with `config.xml`/`menu.json`; items shown in the KUAL menu, conditionally.
2. **Scriptlets (modern jailbreaks).** Same payload, plus small launcher scripts copied to `/mnt/us/documents/`. Each carries `# Name:`/`# Author:` headers so it appears in the library as a book; tapping runs it as root with output shown on screen. Since linkss is a legacy-era hack, `config.sh` defaults `SCREENSAVERFOLDER`/`SCREENSAVERFILE` to the scriptlet-era screensaver hack (`/mnt/us/screensavers/` for kindle-custom-screensaver); linkss is the documented exception. Scheduling (upstart job, RTC wakeups) is unchanged.

**Without KUAL there is no menu and no conditional visibility** — KUAL `menu.json` `"if"` has no scriptlet equivalent. Scriptlets are kept to a minimum (Toggle auto-download, Update now) and appear in the library at all times; enable/disable merge into one toggle that checks the upstart conf, and uninstall stays an SSH-only bin script to avoid library clutter. The toggle is safe in any state; execution feedback comes from the script's stdout being printed on screen via FBink, so the launchers report outcome lines.

## Conclusion

Scriptlet launchers in `documents/` + `config.sh` defaulting to a scriptlet-era screensaver folder give the same functionality as the KUAL extension on newer jailbroken Kindles, without KUAL, MRPI or linkss. The upstart-based scheduling core is common to both options and needs no change (PER-12).
