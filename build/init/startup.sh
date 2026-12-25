#!/bin/bash
# Shared Folder Setup - Cross-platform (Windows/macOS/Linux)
# Author: K. Nemoto
# Version: 1.0.21
#
# The shared folder is always mounted at /home/brain/share on every OS.
# On Windows the external drive must be NTFS: exFAT cannot store POSIX
# ownership, which is what the old /root/share + "mount --bind" workaround
# (and the --privileged flag it needed) was for. macOS works with exFAT too.

echo "=== Setting up shared folder ==="

# chown only when brain cannot write to the share (same fix as
# docker-abis-2027, its LOG.md 19).
# - Docker Desktop (macOS/Windows) already presents the share as writable,
#   and "chown -R" there walks every file through VirtioFS/drvfs: with HCP
#   outputs in the share it can take minutes, and the HEALTHCHECK times out
#   before supervisord starts.
# - Native Linux with uid 1000 is writable too, so the host files keep their
#   owner.
# - Native Linux with another uid needs the chown, which really changes the
#   host owner to uid 1000; the Linux launcher warns about this.
if [[ -d /home/brain/share ]]; then
    if su brain -s /bin/sh -c 'test -w /home/brain/share'; then
        echo "Shared folder is writable by brain; no chown needed"
    else
        echo "Shared folder is not writable by brain; changing owner to brain (uid 1000)..."
        chown -R brain:brain /home/brain/share 2>/dev/null || true
    fi
    echo "Shared folder is ready: /home/brain/share"
else
    echo "INFO: No shared folder configured"
fi

# Screen resolution of the virtual display (docker run -e RESOLUTION=WxHxD).
# "su -" resets the environment, so the value is checked here and passed on
# explicitly; supervisord.conf uses it for Xvfb.
default_resolution=1920x1080x24
if [[ -z "${RESOLUTION:-}" ]]; then
    RESOLUTION=$default_resolution
elif [[ ! "$RESOLUTION" =~ ^[0-9]+x[0-9]+x(8|16|24|32)$ ]]; then
    echo "WARNING: RESOLUTION='$RESOLUTION' is not WIDTHxHEIGHTxDEPTH (e.g. 1600x900x24); using $default_resolution"
    RESOLUTION=$default_resolution
fi
echo "Screen resolution: $RESOLUTION"

# Single-node Slurm for fsl_sub (docker run -e SLURM=off to disable). Runs
# here because the daemons need root, and both the desktop and the
# interactive (-it) start pass through this script.
echo "=== Starting Slurm ==="
/usr/local/bin/slurm-init.sh

echo "=== Starting container ==="
exec su - brain -c "RESOLUTION=$RESOLUTION /usr/local/bin/entrypoint.sh"
