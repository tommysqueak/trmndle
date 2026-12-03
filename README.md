# Trmndle

## Turn your Kindle into a low power TRMNL display.

- Works with TRMNL - Your own server or official TRMNL service
- Ultra low power consumption, can run nearly a week on single charge

## What You Need
- A (jailbroken)[https://kindlemodding.org/jailbreaking/index.html] kindle, greater than 5th Generation Paperwhite 1
- A TRMNL service to provide the images & update schedule. One of:
  - Your own server - [BYOD/S (Bring your device and server)](https://docs.trmnl.com/go/diy/byod-s) 
  - The official TRMNL service - [BYOD setup](https://trmnl.com/byod)

## Installation

The launcher files differ by jailbreak: older jailbreaks launch the extension via KUAL, newer ones (WinterBreak and later) run scriptlets from the documents folder and KUAL does not work there. Copy whichever set applies. See [research/PER-11-scriptlets.md](research/PER-11-scriptlets.md) for the background.

### Prerequisites

- A jailbroken kindle, plus one of:
  - **KUAL v2 or later** plus **linkss** ('screensavers hack') - older jailbreaks
  - A modern jailbreak with the Kindle Modding 'Universal Hotfix' (scriptlet support) plus a scriptlet screensaver hack, e.g. [kindle-custom-screensaver](https://github.com/chengandre/kindle-custom-screensaver)
- **SSH access** (optional) for configuration and testing (USBNet recommended)

Install:

1. Download the latest release and unzip

2. Make a copy of `config_example.sh` to `config.sh` and edit it with your settings:
  - `TRMNL_BASE_URL` - Your TRMNL API endpoint e.g. http://trmnl.local (don't end the URL with a '/')
  - `TRMNL_API_KEY` - Your TRMNL access token
  - `SCREENSAVERFOLDER` & `SCREENSAVERFILE` - default to the scriptlet screensaver folder `/mnt/us/screensavers`; linkss users switch to the linkss paths documented in `config_example.sh`

3. Copy the folder to your kindle at /mnt/us/extensions/onlinescreensaver, use either:
  a) USB - Connect a USB cable to Kindle and your computer and copy the files to the folder
  b) SSH - 
   ```bash
   scp bin/* root@kindle:/mnt/us/extensions/onlinescreensaver/bin/
   ```
   Replace `root@kindle` with your device's host or IP.

4. Copy the launcher files, whichever applies:
  i) KUAL - copy the menu files:
   ```bash
   scp menu.json config.xml root@kindle:/mnt/us/extensions/onlinescreensaver/
   ```
  ii) Scriptlets - copy the documents files:
   a) USB - copy the scripts from the release's `documents/` folder into the kindle's `documents` folder
   b) SSH - 
   ```bash
   scp documents/*.sh root@kindle:/mnt/us/documents/
   ```

5. Enable the scheduled updating, use either:
  i) via KUAL - Open KUAL on the kindle navigate to Online-Screensaver and click 'Enable auto-download'
  ii) via the library - Tap 'Online Screensaver: Toggle auto-download'
  iii) via SSH - SSH to your kindle and run `sh enable.sh` from the ./bin folder

### Without KUAL, where are the menus?

The scriptlets replace KUAL's menu: there are two 'Online Screensaver' items in the library. 'Online Screensaver: Toggle auto-download' checks the upstart conf and toggles auto-download on or off, 'Online Screensaver: Update now' runs a single fetch. Scriptlets have no conditions like KUAL's conditional menu items, so both always appear, whatever the state. Tapping one runs it as root and prints the outcome on screen (via FBink), and both are safe to run repeatedly. To uninstall, SSH to the kindle and run `sh /mnt/us/extensions/onlinescreensaver/bin/uninstall.sh`.

## Troublshooting

The two main things to go wrong are - it fails to download the image or it doesn't automatically update the image on the Kindle screen.

For any problems, first turn on logging via config.sh - `LOGGING=1`

### Check image fetching

Do this first.

1. SSH on to your kindle
2. Run `sh update.sh` - this should run a single fetch from TRMNL
3. Did it download and add the TRMNL image to `/mnt/us/linkss/screensavers`?
4. Check the logs `tail -f /tmp/onlinescreensaver_new.log` and `tail -f /mnt/us/extensions/onlinescreensaver/log/onlinescreensaver.log`
5. Run `sh troubleshoot.sh` - this runs checks and will show any problems with setup

### Check scheduling

If the image is downloading but your not seeing it happen regularly on a schedule, check the following.

1. Hold the power button down on the Kindle for 5s to reboot.
2. Once it restarts, SSH on to your kindle
4. Press the power button - this should trigger an update and logs
4. Check the logs `tail -f /tmp/onlinescreensaver_new.log` and `tail -f /mnt/us/extensions/onlinescreensaver/log/onlinescreensaver.log`
5. Run `sh troubleshoot.sh` - this runs checks and will show any problems with setup

### Classic restart fix

To rule out anything else, restart the Kindle by holding down the power button for 5s.


## How it works

1. Waits for the Kindle to go to sleep
2. Fetches the image and schedule from TRMNL
3. Kindle goes to sleep and shows the custom screensaver (via (ScreenSavers Hack)[https://www.mobileread.com/forums/showthread.php?t=195474], or a scriptlet screensaver hack on newer kindles)
4. Wakes at the next interval provided by TRMNL
5. ... and repeat

## Development

Tools for development are defined in `.mise.toml`, run `mise install` to install.

```bash
shfmt -d bin/*.sh tests/*.sh           # check formatting
shfmt -w bin/*.sh tests/*.sh           # format
shellcheck -s sh bin/*.sh tests/*.sh   # lint
tests/run.sh                           # run test suite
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
