
## Project Overview

This is meant to be installed on run on a Kindle 5th Generations and greater.

On a schedule it fetches an image from a TRMNL service and places it in the Screen Saver hack folder (/mnt/us/linkss/screensavers). Then when the Kindle sleeps it show that custom image as it's screensaver.


## Structure

```
├── KUAL # config and menu
├── bin  # core functionality - shell scripts
└── test # test files that test the core shell scripts
```

### Scripts

All shell scripts on the Kindle. They can't be run where you are running. If you need them to be run on the Kindle ask your Human.

### enable.sh / disable.sh and onlinescreensaver.conf

These all work together to ensure that scheduler.sh runs when the Kindle starts and so is always lisening to wakeup events.

- `enable.sh` Copies `onlinescreensaver.conf` to upstart service for enabling the service
- `enable.sh` Copies `onlinescreensaver.conf` the upstart service configuration, when to run
- `disable.sh` Removes `onlinescreensaver.conf` from upstart and so disables the service

Critical for making sure that when the Kindle restarts scheduling is in place.

#### scheduler.sh

Listens to Kindle wake events so it can update the screensaver image.

- `goingToScreenSaver` - Kindle entering screensaver mode. Prepares Wifi and then runs runs `update.sh`.
- `wakeupFromSuspend` - Kindle waking from RTC alarm. Prepares Wifi and then runs runs `update.sh`.
- `readyToSuspend` - Kindle about to sleep. Schedules the next wake-up, based on the refresh_rate from the TRMNL response. Prevents the Kindle from sleepiing indefinitely.

#### update.sh

Calls `trmnl.sh` to get the next image and copies the downloaded image to the linkss screensaver folder.

This can be run manually via SSH to check downloading.

#### trmnl.sh

Handles all TRMNL interaction. The process is:

1. HTTP request to send device information to TRMNL
2. TRMNL responds with metadata including url to the next image
3. Downloads the next image
4. Extracts refresh_rate from metadata to scheduled next update


#### config_example.sh

Configuration template; this is meant to copied to `config.sh` and edit with users specfific settings. The `config.sh` is never checked in as it contains secrets.

#### troubleshoot.sh

Performs many checks to discover the state of the Kindle setup. Key for troubleshooting problems.


## Tests

- These can be run by you, kindle specific touchpoints are stubbed out
- For changing behaviour write new tests
- Your work is not done unless you've verified by running the tests

## Formatting and linting

Tools defined in `.mise.toml` and style rules in `.editorconfig`.

Scripts must stay POSIX `/bin/sh` (Kindle BusyBox) — no bashisms.

```bash
mise exec -- shfmt -d bin/*.sh tests/*.sh           # check formatting
mise exec -- shfmt -w bin/*.sh tests/*.sh           # format
mise exec -- shellcheck -s sh bin/*.sh tests/*.sh   # lint
```

## Useful Kindle behaviour

### USB-Safe Logging System
- Hybrid logging prevents FAT corruption during USB mass storage mode
- Uses `lipc-get-prop com.lab126.volumd userstoreIsAvailable` to detect USB mounting state
- Logs write to RAM (`/tmp/onlinescreensaver_new.log`) and flush to FAT only when safe
- **Critical fix** for filesystem corruption that could brick Kindle devices

### Power state device research
**Complete Event Sequence Discovered:**
- `goingToScreenSaver` → 60s screensaver timeout → `readyToSuspend` countdown
- **ReadyToSuspend Pattern**: `10 → 8 → 7 → 6 → 2 → 1` (semi-random, ~5s intervals, ~35-40s total)
- `suspending "mem"` → CPU sleep (only seen after wakeup, no action possible)
- **Wake Sequence**: `wakeupFromSuspend` → `resuming` → `t1TimerReset` → `outOfScreenSaver` → `exitingScreenSaver` (all within 1 second)
