#!/usr/bin/env bash
# Installs the upstream universal (x86_64 + arm64) ccache build and puts it first in PATH.
# Homebrew has no Intel-mac bottle for ccache, so `brew install ccache` builds it
# and its whole toolchain (llvm, rust, python...) from source on macos-*-intel.
set -euo pipefail

: "${CCACHE_VERSION:?}" "${CCACHE_SHA256:?}"

dir="$RUNNER_TOOL_CACHE/ccache-$CCACHE_VERSION"
archive="$RUNNER_TEMP/ccache.tar.gz"

curl -fsSL --retry 3 -o "$archive" \
  "https://github.com/ccache/ccache/releases/download/v$CCACHE_VERSION/ccache-$CCACHE_VERSION-darwin.tar.gz"
echo "$CCACHE_SHA256  $archive" | shasum -a 256 -c -

mkdir -p "$dir/bin" "$dir/libexec"
tar xzf "$archive" -C "$dir/bin" --strip-components 1 "ccache-$CCACHE_VERSION-darwin/ccache"
rm "$archive"

# compiler-named symlinks make ccache wrap the real compiler found later in PATH
for cc in cc c++ clang clang++; do
  ln -sf ../bin/ccache "$dir/libexec/$cc"
done

echo "$dir/bin" >> "$GITHUB_PATH"
echo "$dir/libexec" >> "$GITHUB_PATH"
echo "ccache $("$dir/bin/ccache" --print-version) installed in $dir"
# the restored cache carries old counters; the save step reads this run's misses
"$dir/bin/ccache" --zero-stats
