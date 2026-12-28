#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
shopt -s nullglob

BUCKET="nix.barney.dev"
DISTRIBUTION_ID="E7MX12JN3FB53"
TIME_FORMAT="+%Y-%m-%dT%H:%M:%S"

one_hour_ago=$(date -u -d "1 hour ago" "$TIME_FORMAT")

cd "$(mktemp -d)"
mkdir ./roots ./narinfo

echo "checking roots..."
aws s3api list-objects-v2 \
  --bucket "$BUCKET" \
  --prefix 'roots/' \
  --query 'Contents[].[Key,LastModified]' \
  --output text >./root-objects
if [[ "${FORCE:-}" != "true" ]] && ! grep -q '^roots/' ./root-objects; then
  echo "no roots exist"
  exit 1
fi

newest_root=$(cut -f 2 ./root-objects | sort | tail -n 1)
if [[ "${FORCE:-}" != "true" && "$newest_root" > "$one_hour_ago" ]]; then
  echo "an upload started at ${newest_root}, less than 1 hour before this collection"
  exit 1
fi

echo "listing nar files..."
aws s3api list-objects-v2 \
  --bucket "$BUCKET" \
  --prefix nar/ \
  --query "Contents[?LastModified < '${one_hour_ago}'].[Key]" \
  --output text | sort >./old-nars

echo "downloading narinfo files..."
aws s3 cp --only-show-errors --recursive --exclude '*' --include '*.narinfo' "s3://${BUCKET}/" ./narinfo

echo "downloading roots..."
aws s3 cp --only-show-errors --recursive "s3://${BUCKET}/roots/" ./roots
find ./roots -type f -exec sed -nE 's|^/nix/store/([0-9a-z]{32})-.*|\1.narinfo|p' {} + | sort -u >./reachable

find ./narinfo -type f -printf '%f\n' | sort | comm -23 - ./reachable >./expired-narinfo
echo "deleting $(wc -l <./expired-narinfo) narinfo files..."
split -l 1000 ./expired-narinfo ./narinfo-batch-
for batch in ./narinfo-batch-*; do
  jq -Rn '{Objects: [inputs | {Key: .}], Quiet: true}' "$batch" >./delete-request.json
  errors=$(aws s3api delete-objects --bucket "$BUCKET" --delete file://./delete-request.json --query 'Errors' --output json)
  if [[ "$errors" != "null" ]]; then
    echo "$errors"
    exit 1
  fi
done

echo "invalidating the cdn..."
invalidation_id=$(aws cloudfront create-invalidation \
  --distribution-id "$DISTRIBUTION_ID" \
  --paths '/*' \
  --query 'Invalidation.Id' \
  --output text)
aws cloudfront wait invalidation-completed --distribution-id "$DISTRIBUTION_ID" --id "$invalidation_id"

aws s3api list-objects-v2 \
  --bucket "$BUCKET" \
  --prefix roots/ \
  --query 'Contents[].[Key,LastModified]' \
  --output text >./root-objects
newest_root=$(cut -f 2 ./root-objects | sort | tail -n 1)
if [[ "${FORCE:-}" != "true" && "$newest_root" > "$one_hour_ago" ]]; then
  echo "an upload started at ${newest_root}, during this collection"
  exit 1
fi

(cd ./narinfo && xargs rm -f <../expired-narinfo)
find ./narinfo -type f -exec sed -n 's/^URL: //p' {} + | sort -u >./referenced-nars
comm -23 ./old-nars ./referenced-nars >./expired-nars
echo "deleting $(wc -l <./expired-nars) nar files..."
split -l 1000 ./expired-nars ./nar-batch-
for batch in ./nar-batch-*; do
  jq -Rn '{Objects: [inputs | {Key: .}], Quiet: true}' "$batch" >./delete-request.json
  errors=$(aws s3api delete-objects --bucket "$BUCKET" --delete file://./delete-request.json --query 'Errors' --output json)
  if [[ "$errors" != "null" ]]; then
    echo "$errors"
    exit 1
  fi
done

echo "collection complete"
