#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Usage: $0 [--refresh] [--key-file path] [path]"
  echo "  path        store path to sign and upload (default: ./result)"
  echo "  --refresh   re-fetch the signing key from AWS Secrets Manager and update the keychain"
  echo "  --key-file  read the signing key from a file instead of the keychain"
  exit 1
}

REFRESH=0
KEY_FILE=""
STORE_PATH="./result"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --refresh) REFRESH=1 ;;
    --key-file)
      [[ -n "${2:-}" ]] || usage
      KEY_FILE="$2"
      shift
      ;;
    -h|--help) usage ;;
    *) STORE_PATH="$1" ;;
  esac
  shift
done

SECRET_ID="/nix/cache/signing-key"
KEYCHAIN_SERVICE="nix-cache-signing-key"
KEYCHAIN_ACCOUNT="${USER:-}"
CACHE_URL="s3://nix.barney.dev?region=us-east-2"

if [[ -n "$KEY_FILE" ]]; then
  private_key=$(<"$KEY_FILE")
else
  if [[ "$REFRESH" -eq 1 ]]; then
    security delete-generic-password -a "$KEYCHAIN_ACCOUNT" -s "$KEYCHAIN_SERVICE" >/dev/null 2>&1 || true
  fi

  if ! security find-generic-password -a "$KEYCHAIN_ACCOUNT" -s "$KEYCHAIN_SERVICE" -w >/dev/null 2>&1; then
    echo "fetching signing key from AWS Secrets Manager..."
    secret=$(aws secretsmanager get-secret-value \
      --secret-id "$SECRET_ID" \
      --query SecretString \
      --output text)
    private_key=$(echo "$secret" | jq -r '.privateKey')
    security add-generic-password -U -a "$KEYCHAIN_ACCOUNT" -s "$KEYCHAIN_SERVICE" -w "$private_key"
    unset secret
  fi
  private_key=$(security find-generic-password -a "$KEYCHAIN_ACCOUNT" -s "$KEYCHAIN_SERVICE" -w)
fi

echo "signing ${STORE_PATH}..."
nix store sign --verbose \
  --key-file <(printf '%s\n' "$private_key") \
  --recursive "$STORE_PATH"

echo "uploading to ${CACHE_URL}..."
nix path-info --recursive "$STORE_PATH" |
  aws s3 cp - "s3://nix.barney.dev/roots/system.nix/$(basename "$(realpath "$STORE_PATH")")"
nix copy --quiet --max-jobs auto --to "$CACHE_URL" "$STORE_PATH"

echo "successfully uploaded to cache at s3://nix.barney.dev"
