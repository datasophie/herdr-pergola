#!/bin/sh
set -eu

mkdir -p -m 700 "$XDG_RUNTIME_DIR"

# core only resumes kept terminals from a private state directory,
# but a fresh volume hands out group permissions
state="${XDG_STATE_HOME:-$HOME/.local/state}/herdr-core"
mkdir -p "$state"
find "$state" -type d -exec chmod go-rwx {} +

# start the core in the background, it keeps terminals and agents alive between connections
hc server start

# keep the container running and show the core log in the component logs
log="${XDG_STATE_HOME:-$HOME/.local/state}/herdr-core/default/core.log"
exec tail -n 20 -F "$log"
