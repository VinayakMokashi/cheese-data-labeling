#!/usr/bin/env bash
# The README's "Prepare Dataset", done with gcloud instead of the web console:
# create the bucket, its folders cheeses_unlabeled/ and cheeses_labeled/, and upload the unlabeled images.
# Before: download and unzip the course's cheeses_unlabeled.zip into ../dataset/ (next to this repo, like ../secrets),
# without its __MACOSX metadata folder; be signed in with `gcloud auth login`.
# Usage (from the repo folder):  bash scripts/prepare_dataset.sh
set -euo pipefail
cd "$(dirname "$0")/.."    # the repo folder
ts() { date '+%F %T'; }
P=harvard-mlops                      # your GCP project
B=harvard-mlops-cheese-labeling      # your bucket (the README's example is the course's cheese-app-data-demo)
D=../dataset/cheeses_unlabeled       # the unzipped images

echo "[$(ts)] create bucket gs://$B (console defaults: multi-region US, Standard, uniform access, public access prevention)"
gcloud storage buckets create "gs://$B" --project "$P" --location=US --default-storage-class=STANDARD \
  --uniform-bucket-level-access --public-access-prevention

# The console's "Create folder" makes a zero-byte object named "<folder>/"; do the same through the JSON API.
TOKEN=$(gcloud auth print-access-token)
for f in cheeses_unlabeled cheeses_labeled; do
  echo "[$(ts)] create folder $f/"
  curl -sS --fail -o /dev/null -X POST -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/x-directory" \
    --data-binary "" "https://storage.googleapis.com/upload/storage/v1/b/$B/o?uploadType=media&name=$f%2F"
done
unset TOKEN

echo "[$(ts)] upload $(ls "$D" | wc -l) images to gs://$B/cheeses_unlabeled/"
gcloud storage cp "$D"/* "gs://$B/cheeses_unlabeled/"

echo "[$(ts)] verify"
gcloud storage buckets describe "gs://$B" --format='value(name,location,default_storage_class,uniform_bucket_level_access,public_access_prevention)'
echo "images in cheeses_unlabeled/: $(gcloud storage ls "gs://$B/cheeses_unlabeled/" | tr -d '\r' | grep -Eci '\.(jpg|png)$')"
