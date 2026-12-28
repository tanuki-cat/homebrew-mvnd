#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export FORMULA="$tmp/mvnd.rb"
export PATH="$tmp:$PATH"
update=.github/scripts/update-formula.sh
cp Formula/mvnd.rb "$FORMULA"
cat > "$tmp/curl" <<'MOCK'
#!/usr/bin/env bash
file="${!#}"
case "$file" in
  */9.10.0/maven-mvnd-9.10.0-darwin-amd64.zip.sha256) digit=1 ;;
  */9.10.0/maven-mvnd-9.10.0-darwin-aarch64.zip.sha256) digit=2 ;;
  */9.10.0/maven-mvnd-9.10.0-linux-amd64.zip.sha256) digit=3 ;;
  */9.10.0/maven-mvnd-9.10.0-linux-aarch64.zip.sha256)
    case "$FAIL" in
      download) exit 22 ;;
      checksum) echo invalid; exit 0 ;;
    esac
    digit=4 ;;
  *) exit 1 ;;
esac
printf '%064d  %s\r\n' "$digit" "$(basename "$file" .sha256)"
MOCK
chmod +x "$tmp/curl"

expect_failure() {
  cp "$FORMULA" "$tmp/before"
  if "$update" "$1"; then
    echo "Unexpected success for $1" >&2
    exit 1
  fi
  cmp "$tmp/before" "$FORMULA"
}

expect_failure 9.10.0-rc1
FAIL=download expect_failure 9.10.0
FAIL=checksum expect_failure 9.10.0
sed 's/linux-aarch64/linux-amd64/' Formula/mvnd.rb > "$FORMULA"
expect_failure 9.10.0
sed -E 's/^  version ".*"/  version "9.9.0"/' Formula/mvnd.rb > "$FORMULA"
"$update" 9.10.0
grep -qx '  version "9.10.0"' "$FORMULA"
if grep -q '^  revision ' "$FORMULA"; then exit 1; fi
for digit in 1 2 3 4; do
  grep -q "sha256 \"$(printf '%064d' "$digit")\"" "$FORMULA"
done
cp "$FORMULA" "$tmp/before"
"$update" 9.10.0
"$update" 9.9.9
cmp "$tmp/before" "$FORMULA"
