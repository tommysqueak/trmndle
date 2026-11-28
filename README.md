# Trmndle

Turn 

An event-driven screensaver extension that automatically fetches images from a URL at scheduled intervals. Originally developed by [peterson on MobileRead forums](https://www.mobileread.com/forums/showthread.php?t=236104) and enhanced with significant power management improvements, this version transforms your Kindle into an ultra-low-power, always-on display perfect for Home Assistant dashboards, weather displays, or any application that can serve Kindle-compatible full-screen images.

## What You Need

- A KOReader-compatible device with [KOReader](https://github.com/koreader/koreader) installed
  - Kindles need jailbreaking first: [instructions](https://github.com/usetrmnl/trmnl-kindle)
- A TRMNL [BYOD license](https://shop.trmnl.com/products/byod), a [BYOD/S setup](https://docs.trmnl.com/go/diy/byod-s), or your own BYOS server

## Key Features

**Event-Driven Architecture**
- Uses `lipc-wait-event` to respond to power state changes instead of polling
- Only activates during screensaver transitions, suspend/wake cycles, and scheduled updates
- Eliminates complex timing loops in favor of reactive event handling

**Power Efficiency**
- Designed for maximum battery life - a Kindle Basic (2014/7th Generation) can run nearly a week on a single charge
- WiFi automatically disabled after each update cycle to prevent WiFi bring-up issues on wake
- Coordinated with Kindle's power management framework for optimal suspend/wake/RTC scheduling behavior

**Reliable Operation**
- 20-second timeout protection prevents hung updates
- Multi-stage WiFi recovery handles connection issues gracefully
- USB-safe logging system prevents FAT corruption during USB mass storage mode  
- Automatic RTC wakeup scheduling prevents indefinite sleep
- Works across Kindle generations with unified event-driven approach


What You Need

    A KOReader-compatible device with KOReader installed
        Kindles need jailbreaking first: instructions
    A TRMNL BYOD license, a BYOD/S setup, or your own BYOS server


## How It Works

The scheduler operates purely on power state events:

1. **`goingToScreenSaver`** - Device entering screensaver mode → performs immediate update
2. **`wakeupFromSuspend`** - Device waking from RTC alarm → enables WiFi, waits 10s for WiFi, then updates
3. **`readyToSuspend`** - Device about to sleep → calculates and sets RTC timer for next scheduled update

This approach ensures updates happen at the right moments while allowing the device to sleep efficiently between updates.

## Use Cases

- **Home Assistant dashboards** - Display sensor data, weather, calendar, or device status
- **Weather displays** - Automated weather reports and forecasts
- **Daily comics** - Fresh comic strip each morning  
- **Inspirational content** - Quotes, artwork, or rotating imagery
- **Status displays** - Any application that can generate Kindle-compatible images

The key requirement is a server that can provide PNG images in your Kindle's exact screen resolution with optional battery level and charging status parameters.

## Prerequisites

- **KUAL v2 or later** installed
- **linkss installed** ("screensavers hack") 
- **SSH access** (optional) for configuration and testing (USBNet recommended)

## Installation

1. Download and unzip into the extensions folder:
   - Via SSH: `/mnt/us/extensions/`
   - Via USB: `extensions/` folder at root of Kindle volume
   - You should have `extensions/onlinescreensaver/bin/update.sh` and related files present.

2. Copy `config_example.sh` to `config.sh` and edit it with your settings:
   - `TRMNL_BASE_URL` / `TRMNL_API_KEY` - Your TRMNL API endpoint and access token (update frequency comes from the API's `refresh_rate`)
   - `SCREENSAVERFILE` - Path to your screensaver image (the default normally works with linkss)

   `cp config_example.sh config.sh` — `config.sh` is git-ignored, so your personal settings don't get accidently checked in or copied over.

   **Important:** Use an editor that supports Unix line endings (e.g., notepad++ on Windows)

## Deploying

Push updated files from a checkout to a Kindle with SSH access (USBNet or WiFi):

```bash
scp bin/* root@kindle:/mnt/us/extensions/onlinescreensaver/bin/
scp menu.json config.xml root@kindle:/mnt/us/extensions/onlinescreensaver/
```

Replace `root@kindle` with your device's host or IP.

Without SSH, copy the same files over USB instead.

If scripts seem unchanged after a deploy, reboot the Kindle (see Troubleshooting).

## Configuration

The main settings in `config.sh` (your local copy of `config_example.sh`):

```bash
# TRMNL API - update frequency comes from the API's refresh_rate
TRMNL_BASE_URL="https://trmnl.app"
TRMNL_API_KEY="your-access-token"

# Where to save the downloaded image
SCREENSAVERFILE=/mnt/us/linkss/screensavers/bg_ss00.png
```

**Note:** The extension copies images to `/mnt/us/linkss/screensavers/` by default. Back up any existing screensaver images you want to preserve. For predictable results, use only one screensaver image file.

## Usage

**Via KUAL Menu:**
- Update screensaver immediately (one-time)
- Enable/disable automatic updates  
- Uninstall the extension

**Manual Testing (recommended before enabling auto-updates):**
```bash
# Connect via SSH and test manually
/mnt/us/extensions/onlinescreensaver/bin/scheduler.sh &
```

Exit SSH and observe behavior. If issues occur, rebooting the Kindle will restore normal operation.

**Image Requirements:**
- PNG format in your device's exact screen resolution
- "Clean" PNG files work best (test with `eips -f -g image.png` if unsure)

## Device Compatibility

Tested and optimized for Kindle devices with firmware 5 or newer. The event-driven architecture provides consistent behavior across:
- Kindle Paperwhite (all generations)  
- Kindle Basic/Touch models
- Kindle Oasis models

**Note on older 3G models**: Early 3G-era Kindles (pre-2014) typically cannot run this extension due to firmware limitations (maxing out around firmware 2.5-3.1) and many lack WiFi connectivity entirely. The 3G network shutdown in 2021-2022 also eliminated cellular fallback options.

## Power Management Details

The extension coordinates carefully with Kindle's power management:
- **WiFi Usage**: Enabled only during update cycles, then disabled to preserve battery
- **Update Timing**: Scheduled updates use RTC alarms to wake the device at precise intervals
- **Timeout Protection**: Updates complete within 20 seconds or are terminated to prevent battery drain
- **Sleep Coordination**: Properly signals readiness to suspend, allowing normal power management

## Troubleshooting

**No updates occurring:** This is the most common issue during setup and debugging:
- Verify `TRMNL_BASE_URL` is reachable and the API response contains an `image_url`
- **After making config changes:** Always reboot the Kindle (hold power ~5 seconds → "Reboot"). The Kindle's USB filesystem can become wedged with old/corrupted script versions in memory, especially after mounting USB and editing files. Rebooting ensures changes take effect properly.
- Check logs after expected update periods (e.g., after 1 hour with 8-minute intervals) - connectivity issues are often hidden in logs with no visible errors
- SSH to the kindle and run `tail -f /tmp/onlinescreensaver_new.log`. Powering the kindle on/off or letting it go to sleep should trigger updates and log entries.

**Monitoring via logs:** Enable `LOGGING=1` in config.sh and watch `/mnt/us/extensions/onlinescreensaver/log/onlinescreensaver.log`:
```bash
# SSH into Kindle and monitor live
tail -f /mnt/us/extensions/onlinescreensaver/log/onlinescreensaver.log
```
Look for WiFi state changes, RTC timer settings, and any connection failures during expected update windows.

**White screen after update:** Image may not be "clean" PNG or wrong resolution

**High battery drain:** Verify WiFi is being disabled after updates (check logs for "Ensuring WiFi is turned off")

**Device not waking:** Ensure RTC wakeup alarms are being set (visible in logs when `LOGGING=1`)

**Logs:** Enable logging in config.sh and check `extensions/onlinescreensaver/log/onlinescreensaver.log`

## Uninstalling

1. Use KUAL menu to disable auto-updates first
2. Delete the `onlinescreensaver` folder from extensions directory
3. Reboot if you experience any residual behavior

## Development

Tools are defined in `.mise.toml`, run `mise install` to install.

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

## Disclaimer

This extension has been tested primarily on Kindle Paperwhite 2 and other modern Kindle devices. While designed to be safe and reliable, you use this extension at your own risk. The event-driven architecture minimizes system impact, but as with any extension that manages power states, thorough testing is recommended.
