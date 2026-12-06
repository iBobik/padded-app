#!/bin/bash
set -euo pipefail

commit="$GITHUB_SHA"
tag="build-$commit"
archive="Padded-$commit-arm64.zip"
asset="$RUNNER_TEMP/padded-release/$archive"
url="https://github.com/$GITHUB_REPOSITORY/releases/download/$tag/$archive"
scratch="$(mktemp -d "$RUNNER_TEMP/padded-publish.XXXXXX")"
trap 'rm -rf "$scratch"' EXIT

if [[ "$GITHUB_REF" != refs/heads/master || ! "$commit" =~ ^[0-9a-f]{40}$ ||
      "$(git rev-parse HEAD)" != "$commit" ]]; then
  echo 'Publication requires a checkout of the commit that triggered the master build.' >&2
  exit 1
fi

verify_provenance() {
  gh attestation verify "$1" --repo "$GITHUB_REPOSITORY" \
    --source-digest "$commit" --source-ref "$GITHUB_REF" \
    --signer-workflow "$GITHUB_REPOSITORY/.github/workflows/release.yml" \
    --signer-digest "$commit" \
    --deny-self-hosted-runners
}

# The tag is an output of the master build, used only to host its GitHub Release.
if git ls-remote --exit-code origin "refs/tags/$tag" >/dev/null; then
  git fetch --no-tags origin "refs/tags/$tag"
  if [[ "$(git rev-parse 'FETCH_HEAD^{commit}')" != "$commit" ]]; then
    echo "Tag $tag points to a different commit." >&2
    exit 1
  fi
else
  status=$?
  if [[ "$status" != 2 ]]; then exit "$status"; fi
  verify_provenance "$asset"
  git push origin "$commit:refs/tags/$tag"
fi

if ! draft="$(gh release view "$tag" --json isDraft --jq '.isDraft')"; then
  gh release create "$tag" --verify-tag --draft \
    --title "Padded $commit" --notes "Source commit: \`$commit\`. See [release verification](https://github.com/$GITHUB_REPOSITORY/blob/$commit/docs/VERIFYING_RELEASES.md)."
  draft=true
fi

if [[ "$draft" == true ]]; then
  # On retry, keep an existing attested asset even if the build was repeated.
  draft_asset="$scratch/draft/$archive"
  mkdir "$scratch/draft"
  assets="$(gh release view "$tag" --json assets --jq '.assets[].name')"
  if grep -Fxq "$archive" <<< "$assets"; then
    gh release download "$tag" --pattern "$archive" --output "$draft_asset"
    verify_provenance "$draft_asset"
  else
    verify_provenance "$asset"
    gh release upload "$tag" "$asset"
    draft_asset="$asset"
  fi
  gh release edit "$tag" --draft=false --verify-tag --latest=false
fi

# Fetch the same public URL as Homebrew, with no release token in the request.
public_asset="$scratch/$archive"
curl --fail --silent --show-error --location --retry 4 --retry-all-errors --max-time 120 \
  "$url" --output "$public_asset"
if [[ "$draft" == true ]] && ! cmp -s "$draft_asset" "$public_asset"; then
  echo 'The public download differs from the uploaded artifact.' >&2
  exit 1
fi
verify_provenance "$public_asset"
sha256="$(sha256sum "$public_asset" | cut -d ' ' -f 1)"

cask=Casks/padded.rb
cat > "$scratch/padded.rb" <<RUBY
cask "padded" do
  version "$commit"
  sha256 "$sha256"

  url "$url"
  name "Padded"
  desc "Open macOS account desktops in separate fullscreen Spaces"
  homepage "https://github.com/$GITHUB_REPOSITORY"

  depends_on arch: :arm64
  depends_on macos: :tahoe

  app "Padded.app"
end
RUBY
ruby -c "$scratch/padded.rb"
git fetch --no-tags origin "$GITHUB_REF"
git switch --detach FETCH_HEAD
if cmp -s "$cask" "$scratch/padded.rb"; then
  echo "Homebrew already points to $tag."
  exit 0
fi
if [[ "$(git rev-parse HEAD)" != "$commit" ]]; then
  echo 'Master advanced during the build. The release is published; its cask was not changed.'
  exit 0
fi

mkdir -p Casks
cp "$scratch/padded.rb" "$cask"
git add "$cask"
git -c user.name='github-actions[bot]' \
    -c user.email='41898282+github-actions[bot]@users.noreply.github.com' \
    commit -m "Update Padded cask to $commit"
# A normal push also rejects a concurrent update after the fetch above.
if ! git push origin "HEAD:$GITHUB_REF"; then
  git fetch --no-tags origin "$GITHUB_REF"
  if [[ "$(git rev-parse FETCH_HEAD)" == "$commit" ]]; then
    echo 'The publishing token must be allowed to update master directly.' >&2
    exit 1
  fi
  echo 'Master advanced before the cask could be updated.'
fi
