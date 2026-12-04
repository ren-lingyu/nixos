set -eu

if ! command -v flatpak >/dev/null 2>&1; then
  printf '%s\n' 'flatpak not found in PATH' >&2
  exit 1
fi

# Resolve profile and result symlinks to locate this package's own files.
script="$(readlink -f -- "$0")"
out="$(dirname "$(dirname "$script")")"

# Use the installed application's runtime, not the Nix build-time libraries.
exec flatpak run \
  --filesystem="$out:ro" \
  --unset-env=LD_PRELOAD \
  --command=sh com.tencent.wemeet -eu -c '
        for loader in /lib*/"$1" /usr/lib*/"$1" /usr/lib/*/"$1"; do
            if [ -x "$loader" ]; then
                "$loader" "$2" 1
                LD_PRELOAD="$3" exec "$loader" "$2" 3
            fi
        done
        printf "%s\n" "Runtime dynamic linker not found: $1" >&2
        exit 1
    ' sh "$loaderName" \
  "$out/libexec/wemeet-portal-source-test" \
  "$out/lib/libwemeet-portal-source.so"
