#!/usr/bin/env bash
set -euo pipefail

# Remove this backport once Flutter stable includes the iOS launch fix.
# https://github.com/flutter/flutter/pull/193142
upstream_fix=c3ed85ef987759ee54a6bce275490cde2a238dc1
sdk=${FLUTTER_ROOT:?Flutter setup must export FLUTTER_ROOT}
script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
patch="$script_dir/../.github/patches/flutter-ios-simulator-log-stream.patch"

if { git -C "$sdk" cat-file -e "${upstream_fix}^{commit}" 2>/dev/null &&
     git -C "$sdk" merge-base --is-ancestor "$upstream_fix" HEAD; } ||
   git -C "$sdk" apply --reverse --check "$patch" 2>/dev/null; then
  exec flutter test "$@"
fi

tools="$sdk/packages/flutter_tools"
package_config="$tools/.dart_tool/package_config.json"
if ! jq -e 'any(.packages[]; .name == "flutter_tools" and .rootUri == "../")' "$package_config" >/dev/null; then
  echo 'Flutter tools package configuration cannot be relocated.' >&2
  exit 1
fi

# Keep the installed SDK and the GitHub Actions cache free of patched files.
overlay=$(mktemp -d "${TMPDIR:-/tmp}/flutter-ios-tools.XXXXXXXX")
trap 'rm -rf -- "$overlay"' EXIT
mkdir "$overlay/.dart_tool"
cp -R "$tools/bin" "$tools/lib" "$tools/packages" "$overlay/"
cp "$package_config" "$overlay/.dart_tool/package_config.json"
git -C "$overlay" apply -p3 "$patch"

"$sdk/bin/cache/dart-sdk/bin/dart" --packages="$overlay/.dart_tool/package_config.json" \
  "$overlay/bin/flutter_tools.dart" --no-version-check test "$@"
