#!/bin/bash

set -e

# CHANGED: Windows Git Bash: stop it rewriting the /secrets and /app paths (no effect elsewhere)
export MSYS_NO_PATHCONV=1

# Build the image based on the Dockerfile
docker build -t data-label-cli -f Dockerfile .


# Remove container if it exists
docker rm -f data-label-cli 2>/dev/null || true


# CHANGED: -ti only when there is a terminal; piped commands (no terminal) run with -i
if [ -t 0 ]; then TI="-ti"; else TI="-i"; fi

# Run data-label-cli container
# CHANGED: mount this folder, "$(pwd)", at /app (was "$(pwd)/../data-labeling", which is empty in a clone whose
#          folder has another name, such as cheese-data-labeling)
# CHANGED: GCP_PROJECT="harvard-mlops" and GCS_BUCKET_NAME="harvard-mlops-cheese-labeling", my own project and bucket
#          (were ac215-project and cheese-app-data-demo; the README says to change the bucket name here)
docker run --rm $TI \
  --name data-label-cli \
  --network data-labeling-network \
  -v "$(pwd)/../secrets:/secrets" \
  -v "$(pwd):/app" \
  -e GOOGLE_APPLICATION_CREDENTIALS="/secrets/data-service-account.json" \
  -e GCP_PROJECT="harvard-mlops" \
  -e GCP_ZONE="us-central1-a" \
  -e GCS_BUCKET_NAME="harvard-mlops-cheese-labeling" \
  -e LABEL_STUDIO_URL="http://data-label-studio:8080" \
  data-label-cli