#!/bin/bash
set -euo pipefail

commit="$GITHUB_SHA"
tag="build-$commit"
archive="Padded-$commit-arm64.zip"
sources="Padded-$commit-source.tar.gz"
artifact="$RUNNER_TEMP/padded-release"
release_url="https://github.com/$GITHUB_REPOSITORY/releases/download/$tag"
url="$release_url/$archive"
scratch="$(mktemp -d "$RUNNER_TEMP/padded-publish.XXXXXX")"
trap 'rm -rf "$scratch"' EXIT

report() {
  echo "$1"
  if [[ -n ${GITHUB_STEP_SUMMARY:-} ]]; then
    printf '### Padded %s\n\n%s\n' "$commit" "$1" >> "$GITHUB_STEP_SUMMARY"
  fi
}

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

verify_provenance "$artifact/$archive"
verify_provenance "$artifact/$sources"

push_release_ref() {
  local authorization
  authorization="$(printf 'x-access-token:%s' "${PADDED_PUBLISH_TOKEN:?}" | base64 -w 0)"
  printf '::add-mask::%s\n' "$authorization"
  GIT_CONFIG_COUNT=1 \
    GIT_CONFIG_KEY_0=http.https://github.com/.extraheader \
    GIT_CONFIG_VALUE_0="AUTHORIZATION: basic $authorization" \
    git push origin "$1"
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
  push_release_ref "$commit:refs/tags/$tag"
fi

if ! draft="$(gh release view "$tag" --json isDraft --jq '.isDraft')"; then
  gh release create "$tag" --verify-tag --draft \
    --title "Padded $commit" --notes "Source commit: \`$commit\`. [Complete corresponding source]($release_url/$sources). See [release verification](https://github.com/$GITHUB_REPOSITORY/blob/$commit/docs/VERIFYING_RELEASES.md)."
  draft=true
fi

if [[ "$draft" == true ]]; then
  # On retry, keep existing attested assets even if the build was repeated.
  mkdir "$scratch/draft"
  assets="$(gh release view "$tag" --json assets --jq '.assets[].name')"
  for name in "$archive" "$sources"; do
    if grep -Fxq "$name" <<< "$assets"; then
      gh release download "$tag" --pattern "$name" --output "$scratch/draft/$name"
      verify_provenance "$scratch/draft/$name"
    else
      gh release upload "$tag" "$artifact/$name"
      cp "$artifact/$name" "$scratch/draft/$name"
    fi
  done
  gh release edit "$tag" --draft=false --verify-tag --latest=false
fi

# Fetch the same public URL as Homebrew, with no release token in the request.
for name in "$archive" "$sources"; do
  public_asset="$scratch/$name"
  curl --fail --silent --show-error --location --retry 4 --retry-all-errors --max-time 120 \
    "$release_url/$name" --output "$public_asset"
  if [[ "$draft" == true ]] && ! cmp -s "$scratch/draft/$name" "$public_asset"; then
    echo "The public download differs from the uploaded artifact: $name" >&2
    exit 1
  fi
  verify_provenance "$public_asset"
done
sha256="$(sha256sum "$scratch/$archive" | cut -d ' ' -f 1)"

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
  report "Homebrew already points to $tag."
  exit 0
fi
if [[ "$(git rev-parse HEAD)" != "$commit" ]]; then
  report 'Master advanced during the build. The release is published; its cask was not changed.'
  exit 0
fi

mkdir -p Casks
cp "$scratch/padded.rb" "$cask"
git add "$cask"
git -c user.name='github-actions[bot]' \
    -c user.email='41898282+github-actions[bot]@users.noreply.github.com' \
    commit -m "Update Padded cask to $commit"
# A normal push also rejects a concurrent update after the fetch above.
if ! push_release_ref "HEAD:$GITHUB_REF"; then
  git fetch --no-tags origin "$GITHUB_REF"
  if [[ "$(git rev-parse FETCH_HEAD)" == "$commit" ]]; then
    echo 'The publishing token must be allowed to update master directly.' >&2
    exit 1
  fi
  report 'Master advanced before the cask could be updated.'
else
  report "Published $tag and updated the Homebrew cask."
fi
