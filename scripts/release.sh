#!/bin/zsh
# Packages SiteForge and publishes it as a GitHub release, which the in-app updater reads.
#   scripts/release.sh                 package, then publish v<version> with notes from git log
#   scripts/release.sh --notes file    use these release notes
#   scripts/release.sh --draft         make a draft release (the updater ignores drafts)
# Raise the version first, in SiteForge.app/Contents/Info.plist, APP_VERSION in
# blood-engine/update.blood, blood-engine/package.blood and package.json.
# The repository is SiteForgeUpdateRepository in Info.plist. It must be public: the updater asks
# without a login. Needs gh, signed in, and every commit pushed.
set -euo pipefail
here=${0:A:h:h}
notes_file="" draft=()
while (( $# )); do
  case $1 in
    --notes) notes_file=$2; shift 2 ;;
    --draft) draft=(--draft); shift ;;
    *) echo "unknown option $1"; exit 2 ;;
  esac
done
plist="$here/SiteForge.app/Contents/Info.plist"
version=$(plutil -extract CFBundleShortVersionString raw "$plist")
repo=$(plutil -extract SiteForgeUpdateRepository raw "$plist")
check_version() { [[ "$2" == "$version" ]] || { echo "$1 ($2) and Info.plist ($version) differ"; exit 1; }; }
check_version "APP_VERSION in update.blood" "$(sed -n 's/^pub const APP_VERSION: str = "\(.*\)"$/\1/p' "$here/blood-engine/update.blood")"
check_version "package.blood" "$(sed -n 's/^    version: "\(.*\)"$/\1/p' "$here/blood-engine/package.blood")"
check_version "package.json" "$(plutil -extract version raw "$here/package.json")"
[[ -z "$(git -C "$here" status --porcelain)" ]] || { echo "commit your changes first: the release is tagged on a commit"; exit 1; }
visibility=$(gh repo view "$repo" --json visibility -q .visibility) || { echo "there is no repository $repo that gh can see"; exit 1; }
[[ "$visibility" == PUBLIC ]] || echo "warning: $repo is $visibility, so installed copies cannot see its releases"
commit=$(git -C "$here" rev-parse HEAD)
gh api "repos/$repo/commits/$commit" --silent 2>/dev/null || { echo "push $commit to $repo first"; exit 1; }
tag="v$version"
if gh release view "$tag" --repo "$repo" >/dev/null 2>&1; then echo "$tag is already released on $repo"; exit 1; fi

"$here/scripts/package.sh" | tee /dev/stderr | grep "^notarized: yes" >/dev/null || { echo "not published: the build is not notarized, or packaging failed"; exit 1; }
zip="$here/dist/SiteForge-$version.zip"
[[ -f "$zip" ]] || { echo "no $zip"; exit 1; }

if [[ -z "$notes_file" ]]; then
  notes_file=$(mktemp)
  previous=$(gh release view --repo "$repo" --json tagName -q .tagName 2>/dev/null || true)
  {
    echo "## What's new"
    echo
    if [[ -n "$previous" ]] && git -C "$here" rev-parse -q --verify "$previous" >/dev/null; then
      git -C "$here" log --format='- %s' "$previous..HEAD"
    else
      git -C "$here" log -1 --format='- %s'
    fi
    echo
    echo "## Install"
    echo
    echo "For Macs with Apple silicon and macOS 15 or later. Unzip, drag SiteForge.app to Applications, and open it. Copies that are already installed update themselves."
  } > "$notes_file"
fi
gh release create "$tag" "$zip" --repo "$repo" --target "$commit" --title "SiteForge $version" --notes-file "$notes_file" "${draft[@]}"
echo "released $tag on $repo"
