# Trmndle

## Turn your Kindle into a low power TRMNL display.

- Works with TRMNL - Your own server or official TRMNL service
- Ultra low power consumption, can run nearly a week on single charge

## What You Need
- A [jailbroken](https://kindlemodding.org/jailbreaking/index.html) kindle, greater than 5th Generation Paperwhite 1
- A TRMNL service to provide the images & update schedule. One of:
  - Your own server - [BYOD/S (Bring your device and server)](https://docs.trmnl.com/go/diy/byod-s)
  - The official TRMNL service - [BYOD setup](https://trmnl.com/byod)

## Installation

### Prerequisites

- A jailbroken kindle, with one of:
  - A modern jailbreak with the Kindle Modding 'Universal Hotfix' (scriptlet support) plus a scriptlet screensaver hack, e.g. [kindle-custom-screensaver](https://github.com/chengandre/kindle-custom-screensaver)
  - **KUAL v2 or later** plus **linkss** ('screensavers hack') - older jailbreaks
- **SSH access** (optional) for configuration and testing (USBNet recommended)

### Install

1. Download `trmndle.zip` from the [latest release](https://github.com/tommysqueak/trmndle/releases/latest) and unzip it - you get a `trmndle` folder

2. Make a copy of `trmndle/bin/config_example.sh` to `trmndle/bin/config.sh` and edit it with your settings:
    - `TRMNL_BASE_URL` - Your TRMNL API endpoint e.g. http://trmnl.local (don't end the URL with a '/')
    - `TRMNL_API_KEY` - Your TRMNL access token
    - `SCREENSAVERFOLDER` & `SCREENSAVERFILE` - the default is `/mnt/us/screensavers`; linkss users switch to the linkss paths documented in `config_example.sh`

3. Copy the `trmndle` folder to your kindle at /mnt/us/extensions/trmndle, use either:
   - a) USB - Connect a USB cable to Kindle and your computer and copy the folder to /mnt/us/extensions
   - b) SSH -
     ```bash
     ssh root@kindle mkdir -p /mnt/us/extensions/trmndle
     scp -r trmndle/* root@kindle:/mnt/us/extensions/trmndle/
     ```
     Replace `root@kindle` with your device's host or IP.

4. Copy the launcher files (not needed if it's a KUAL installation) - copy the scripts from the `trmndle/documents/` folder into the kindle's `documents` folder:
   - a) USB - Connect a USB cable and copy them across
   - b) SSH -
     ```bash
     scp trmndle/documents/*.sh root@kindle:/mnt/us/documents/
     ```

5. Enable the scheduled updating, use either:
   - i) via KUAL - Open KUAL on the kindle navigate to Trmndle and click 'Enable auto-download'
   - ii) via the library - Tap 'Trmndle: Toggle auto-download'
   - iii) via SSH - SSH to your kindle and run `sh enable.sh` from the ./bin folder

### Check the copy

Once the files are copied, your kindle should look like this (scriptlet install, default config):

```text
/ (Kindle root storage)
├── documents/
│   ├── trmndle-toggle.sh
│   └── trmndle-update.sh
├── extensions/
│   └── trmndle/
│       ├── bin/
│       │   ├── config.sh
│       │   ├── config_example.sh
│       │   ├── disable.sh
│       │   ├── enable.sh
│       │   ├── scheduler.sh
│       │   ├── trmndle.conf
│       │   ├── trmnl.sh
│       │   ├── troubleshoot.sh
│       │   ├── uninstall.sh
│       │   ├── update.sh
│       │   └── utils.sh
│       ├── config.xml
│       └── menu.json
└── screensavers/
    └── trmnl.png
```

- KUAL users have `config.xml` & `menu.json` but no `documents/` files; scriptlet users the other way round
- `screensavers/trmnl.png` appears after the first update - linkss users find `bg_ss00.png` under `/mnt/us/linkss/screensavers`

## Troublshooting

The two main things to go wrong are - it fails to download the image or it doesn't automatically update the image on the Kindle screen.

For any problems, first turn on logging via config.sh - `LOGGING=1`

### Check image fetching

Do this first.

1. SSH on to your kindle
2. Run `sh update.sh` - this should run a single fetch from TRMNL
3. Did it download and add the TRMNL image to `/mnt/us/linkss/screensavers`?
4. Check the logs `tail -f /tmp/trmndle_new.log` and `tail -f /mnt/us/extensions/trmndle/log/trmndle.log`
5. Run `sh troubleshoot.sh` - this runs checks and will show any problems with setup

### Check scheduling

If the image is downloading but your not seeing it happen regularly on a schedule, check the following.

1. Hold the power button down on the Kindle for 5s to reboot.
2. Once it restarts, SSH on to your kindle
3. Press the power button - this should trigger an update and logs
4. Check the logs `tail -f /tmp/trmndle_new.log` and `tail -f /mnt/us/extensions/trmndle/log/trmndle.log`
5. Run `sh troubleshoot.sh` - this runs checks and will show any problems with setup

### Classic restart fix

To rule out anything else, restart the Kindle by holding down the power button for 5s.


## How it works

1. Waits for the Kindle to go to sleep
2. Fetches the image and schedule from TRMNL
3. Kindle goes to sleep and the installed custom screensaver extension shows the image as a screensaver
4. Wakes at the next interval provided by TRMNL
5. ... and repeat

## Development

Tools for development are defined in `.mise.toml`, run `mise install` to install.

```bash
shfmt -d bin/*.sh tests/*.sh release.sh          # check formatting
shfmt -w bin/*.sh tests/*.sh release.sh          # format
shellcheck -s sh bin/*.sh tests/*.sh release.sh  # lint
tests/run.sh                                     # run test suite
```

### Code style

- Code style follows google.github.io/styleguide/shellguide.html
- Formatting rules in `.editorconfig`.
- Shell scripts must stay POSIX `/bin/sh` — the Kindle's shell is BusyBox, so no bashisms.

## Future
- Test and verify changes in a real-ish kindle environment - https://github.com/katadelos/eink-emulator
- Plugins - Trmnl becomes a plugin. Other fetch strategies become plugins e.g. simple url fetch on a schedule the O.G., Home-assistant.

## Credits

- Originally developed by [peterson on MobileRead forums](https://www.mobileread.com/forums/showthread.php?t=236104)
- Kindle PW2 support by Nico Kuhn https://github.com/Kuhno92/onlinescreensaverPW2
- Event driven power management by Matt Falcon https://github.com/FalconFour/onlinescreensaverPW2

## Disclaimer

As with all jailbreaks and extension use this at your own risk.

## Trademarks

Kindle is a trademark of Amazon.com, Inc. or its affiliates. TRMNL is a trademark of TRMNL Holdings LLC. This project is not affiliated with, endorsed by, or sponsored by either company.
