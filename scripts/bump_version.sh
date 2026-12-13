#!/usr/bin/env nix-shell
#!nix-shell -p bash git-cliff yq -i bash

# Helper function as yq deletes empty lines and comments
yqkeep() {
  tmp1=$(mktemp)
  tmp2=$(mktemp)
  yq -y . "$2" > "$tmp1"
  yq -y "$1" "$2" > "$tmp2"
  diff=$(diff "$tmp1" "$tmp2")
  echo "$diff" > "$tmp1"
  patch -s --no-backup-if-mismatch --input "$tmp1" "$2"
}

WORKDIR=$(dirname "$0")
cd "$WORKDIR" || exit

metadata="../metadata/com.schwegelbin.openbible.yml"
version=$(git-cliff -w .. --bumped-version 2>/dev/null | grep -oE '[0-9]+.[0-9]+.[0-9]+')
versioncode=$(($(yq -e '.CurrentVersionCode' "$metadata") + 1))

yqkeep ".CurrentVersion = \"$version\"" "$metadata"
yqkeep ".CurrentVersionCode = $versioncode" "$metadata"

git-cliff -w .. --bump -o ../docs/CHANGELOG.md 2>/dev/null

for file in ../*/build.gradle.kts; do
  [[ -f "$file" ]] || continue
  sed -i "s/compileSdk { version = release(.*) { minorApiLevel = .* } }/compileSdk { version = release($(yq -e '.SdkVersion.Target.Major' "$metadata")) { minorApiLevel = $(yq -e '.SdkVersion.Target.Minor' "$metadata") } }/" "$file"
  sed -i "s/compileSdk = .*/compileSdk = $(yq -e '.SdkVersion.Target.Major' "$metadata")/" "$file"
  sed -i "s/compileSdkMinor = .*/compileSdkMinor = $(yq -e '.SdkVersion.Target.Minor' "$metadata")/" "$file"
  sed -i "s/minSdk = .*/minSdk = $(yq -e '.SdkVersion.Min.Major' "$metadata")/" "$file"
  sed -i "s/packageVersion = .*/packageVersion = $(yq -e '.CurrentVersion' "$metadata")/" "$file"
  sed -i "s/versionCode = .*/versionCode = $(yq -e '.CurrentVersionCode' "$metadata")/" "$file"
  sed -i "s/versionName = .*/versionName = $(yq -e '.CurrentVersion' "$metadata")/" "$file"
  sed -i "s/JavaVersion.VERSION_.*/JavaVersion.VERSION_$(yq -e '.JavaVersion' "$metadata")/" "$file"
done

echo "
Bumping Version Codes...

Create Changelogs:
\`\`\`
vi metadata/en-US/changelogs/$versioncode.txt
vi metadata/de/changelogs/$versioncode.txt
\`\`\`

Update Screenshots:
\`\`\`
imv metadata/en-US/images/phoneScreenshots/*.png
imv metadata/en-US/images/tenInchScreenshots/*.png
\`\`\`

Push:
\`\`\`
git commit -m \"chore: bump to $version\"
git push origin main
git tag -a v$version -m \"v$version\"
git push origin v$version
\`\`\`
"
