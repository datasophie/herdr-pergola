#!/bin/sh
set -eu

mkdir -p -m 700 "$XDG_RUNTIME_DIR"

# start the core in the background, it keeps terminals and agents alive between connections
hc server start

# keep the container running and show the core log in the component logs
log="${XDG_STATE_HOME:-$HOME/.local/state}/herdr-core/default/core.log"
exec tail -n 20 -F "$log"
