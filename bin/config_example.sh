#############################################################################
### ONLINE-SCREENSAVER CONFIGURATION SETTINGS
###
### Copy this file to config.sh (same folder) and edit your settings:
###   cp config_example.sh config.sh
### config.sh is machine-specific and not tracked by git.
#############################################################################

# folder that holds the screensavers
SCREENSAVERFOLDER=/mnt/us/linkss/screensavers

# In which file to store the downloaded image. Make sure this is a valid
# screensaver file. E.g. check the current screensaver folder to see what
# the first filename is, then just use this. THIS FILE WILL BE OVERWRITTEN!
SCREENSAVERFILE=$SCREENSAVERFOLDER/bg_ss00.png

# For scriptlet installs on newer Kindles (no linkss) point these at your
# scriptlet screensaver hack folder instead, e.g:
#SCREENSAVERFOLDER=/mnt/us/screensavers
#SCREENSAVERFILE=$SCREENSAVERFOLDER/trmnl.png

# Whether to create log output (1) or not (0).
LOGGING=0

# Where to log to - either /dev/stderr for console output, or an absolute
# file path (beware that this may grow large over time!)
#LOGFILE=/dev/stderr
LOGFILE=/mnt/us/extensions/onlinescreensaver/log/onlinescreensaver.log

# the temporary file to download the screensaver image to
TMPFILE=/tmp/tmp.onlinescreensaver.png

# TRMNL API - update frequency comes from the API's refresh_rate
TRMNL_BASE_URL=
TRMNL_API_KEY=
