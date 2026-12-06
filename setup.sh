#!/usr/bin/env bash
# shellcheck disable=SC2153  # VERSION, OS, ARCH and DIR come from action.yml
# Steps of the setup-quran-pm action (action.yml). Runs in bash on every runner OS, Git Bash on
# Windows.
#
#   setup.sh resolve   reads VERSION, writes version, os, arch, dir and binary to $GITHUB_OUTPUT
#   setup.sh download  reads VERSION, OS, ARCH and DIR; downloads the binary into DIR as
#                      quran-pm (quran-pm.exe on Windows) after checking it against SHA256SUMS,
#                      plus copies named quran (the alias) and itqan (the name before the rename
#                      from itqan-cli)
#
# Releases from 0.10.0 have quran-pm-<version>-<platform> binaries; earlier ones (itqan-cli) have
# itqan-<version>-<platform>. Both are found.
set -euo pipefail

REPO="${QURAN_PM_REPO:-${ITQAN_CLI_REPO:-Itqan-community/quran-pm}}"

fail() {
  echo "::error::$1"
  exit 1
}

resolve() {
  local version="${VERSION#v}"
  if [ -z "$version" ] || [ "$version" = latest ]; then
    # The /releases/latest page redirects to the latest final release's tag. Unlike the REST
    # API, it has no rate limit and needs no token. Only the redirect is read: the release
    # page it points to is slow to render and sometimes times out.
    local url
    url="$(curl -fsS --retry 5 -o /dev/null -w '%{redirect_url}' "https://github.com/$REPO/releases/latest")" \
      || fail "Could not look up the latest quran-pm release"
    version="${url##*/tag/v}"
    [ "$version" != "$url" ] || fail "Could not read the latest quran-pm version from $url"
  fi

  local os arch ext=""
  case "$RUNNER_OS" in
    Linux) os=linux ;;
    macOS) os=macos ;;
    Windows) os=windows; ext=".exe" ;;
    *) fail "setup-quran-pm doesn't support $RUNNER_OS runners" ;;
  esac
  case "$RUNNER_ARCH" in
    X64) arch=x86_64 ;;
    ARM64) arch=arm64 ;;
    *) fail "setup-quran-pm doesn't support $RUNNER_ARCH runners" ;;
  esac
  if [ "$os-$arch" = windows-arm64 ]; then
    fail "quran-pm has no Windows arm64 binary; use an x64 Windows runner"
  fi

  {
    echo "version=$version"
    echo "os=$os"
    echo "arch=$arch"
    echo "dir=$RUNNER_TOOL_CACHE/quran-pm/$version/$arch"
    echo "binary=$RUNNER_TOOL_CACHE/quran-pm/$version/$arch/quran-pm$ext"
  } >> "$GITHUB_OUTPUT"
}

sha256() {
  if command -v sha256sum > /dev/null; then
    sha256sum "$1" | cut -d' ' -f1
  else
    shasum -a 256 "$1" | cut -d' ' -f1
  fi
}

download() {
  local ext=""
  [ "$OS" = windows ] && ext=".exe"
  local target="$DIR/quran-pm$ext"
  if [ -x "$target" ] && [ -x "$DIR/quran$ext" ] && [ -x "$DIR/itqan$ext" ]; then
    echo "quran-pm $VERSION is already in $DIR"
    return
  fi

  local base="https://github.com/$REPO/releases/download/v$VERSION"
  local tmp
  tmp="$(mktemp -d)"
  curl -fsSL --retry 5 -o "$tmp/SHA256SUMS" "$base/SHA256SUMS" \
    || fail "Could not download SHA256SUMS for quran-pm $VERSION. Is $VERSION a released version? See https://github.com/$REPO/releases"
  local name expected=""
  for prefix in quran-pm itqan; do
    name="$prefix-$VERSION-$OS-$ARCH$ext"
    expected="$(awk -v n="$name" '$2 == n || $2 == "*" n { print $1 }' "$tmp/SHA256SUMS")"
    [ -z "$expected" ] || break
  done
  [ -n "$expected" ] || fail "quran-pm $VERSION has no quran-pm-$VERSION-$OS-$ARCH$ext binary"

  echo "Downloading $base/$name"
  curl -fsSL --retry 5 -o "$tmp/$name" "$base/$name" || fail "Could not download $name"
  local actual
  actual="$(sha256 "$tmp/$name")"
  [ "$actual" = "$expected" ] || fail "Checksum mismatch for $name: expected $expected, got $actual"

  mkdir -p "$DIR"
  chmod +x "$tmp/$name"
  mv "$tmp/$name" "$target"
  # The alias, and the old command name for workflows that still run `itqan` (run under it,
  # quran-pm prints a one-line rename notice).
  cp "$target" "$DIR/quran$ext"
  cp "$target" "$DIR/itqan$ext"
  rm -rf "$tmp"
}

case "${1:-}" in
  resolve) resolve ;;
  download) download ;;
  *) fail "usage: setup.sh resolve|download" ;;
esac
