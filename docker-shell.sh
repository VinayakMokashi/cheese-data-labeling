#!/bin/bash

set -e

# CHANGED: Windows Git Bash: stop it rewriting the /label-studio/data and /secrets paths (no effect elsewhere)
export MSYS_NO_PATHCONV=1

# Create the network if it doesn't exist
docker network inspect data-labeling-network >/dev/null 2>&1 || docker network create data-labeling-network
 
# Remove container if it exists
docker rm -f data-label-studio 2>/dev/null || true
 
# Run data-label-studio container
# CHANGED: -p 127.0.0.1:8080:8080 (was 8080:8080, which publishes Label Studio and its default login to the whole network)
# CHANGED: GCP_PROJECT="harvard-mlops", my own project (was ac215-project)
docker run -d \
  --name data-label-studio \
  --network data-labeling-network \
  -p 127.0.0.1:8080:8080 \
  -v "$(pwd)/docker-volumes/label-studio:/label-studio/data" \
  -v "$(pwd)/../secrets:/secrets" \
  -e LABEL_STUDIO_DISABLE_SIGNUP_WITHOUT_LINK="true" \
  -e LABEL_STUDIO_USERNAME="pavlos@seas.harvard.edu" \
  -e LABEL_STUDIO_PASSWORD="awesome" \
  -e GOOGLE_APPLICATION_CREDENTIALS="/secrets/data-service-account.json" \
  -e GCP_PROJECT="harvard-mlops" \
  -e GCP_ZONE="us-central1-a" \
  heartexlabs/label-studio:latest

