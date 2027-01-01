#!/bin/bash

set -e

# CHANGED: Windows Git Bash: stop it rewriting container paths (no effect elsewhere)
export MSYS_NO_PATHCONV=1

# Create the network if we don't have it yet
docker network inspect data-labeling-network >/dev/null 2>&1 || docker network create data-labeling-network

# Build the image based on the Dockerfile
docker build -t data-label-cli -f Dockerfile .

# CHANGED: -T (no TTY) when commands are piped in; the entrypoint's bash reads them from stdin
if [ -t 0 ]; then T=""; else T="-T"; fi

# Run All Containers
docker-compose run --rm $T --service-ports data-label-cli
