#!/bin/bash
# Kite installer: shows the license, asks what to install, then installs exactly that.
#
#   ./install.sh                         interactive (license, components, prefix, PATH)
#   ./install.sh --accept-license --yes  non-interactive: default components (add --components a,b,c to choose)
#   ./install.sh --uninstall             remove what this installer installed (--prefix DIR to say where)
#   ./install.sh --list                  show the components and exit
#
# Options: --prefix DIR (default ~/.local, /usr/local for root)   --components compiler,std,community,docs,examples
#          --path | --no-path (add / do not add <prefix>/bin to PATH in ~/.profile)   --dry-run   -h | --help
#
# Nothing is written before the license is accepted and the summary confirmed. Files are checked against SHA256SUMS first.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
VERSION="$(cat "$HERE/VERSION" 2>/dev/null || echo 1.5.0)"
PREFIX=""; PREFIX_GIVEN=0; COMPONENTS=""; ACCEPT=0; YES=0; DRY=0; UNINSTALL=0; LIST=0; PATHOPT=""

die()  { echo "error: $*" >&2; exit 1; }
say()  { printf '%s\n' "$*"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --prefix) PREFIX="${2:?--prefix needs a directory}"; PREFIX_GIVEN=1; shift 2 ;;
    --components) COMPONENTS="${2:?--components needs a list}"; shift 2 ;;
    --accept-license) ACCEPT=1; shift ;;
    --yes|-y) YES=1; shift ;;
    --dry-run) DRY=1; shift ;;
    --uninstall) UNINSTALL=1; shift ;;
    --list) LIST=1; shift ;;
    --path) PATHOPT=yes; shift ;;
    --no-path) PATHOPT=no; shift ;;
    -h|--help) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die "unknown option: $1 (try --help)" ;;
  esac
done

# The components, their labels and their defaults come from konfig.toml (next to this script); without it the built-in list is used.
KONFIG="$HERE/konfig.toml"
[ -f "$HERE/konfig.sh" ] && . "$HERE/konfig.sh"
if [ -f "$KONFIG" ] && declare -F konfig_list >/dev/null; then
  mapfile -t COMP_IDS < <(konfig_list "$KONFIG" installer components)
fi
[ "${#COMP_IDS[@]}" -gt 0 ] 2>/dev/null || COMP_IDS=(compiler std community docs examples)
comp_label() {
  if [ -f "$KONFIG" ] && declare -F konfig_get >/dev/null; then
    local l; l="$(konfig_get "$KONFIG" "installer.component.$1" label "")"; [ -n "$l" ] && { echo "$l"; return; }
  fi
  case "$1" in
    compiler)  echo "Compiler           kite, kitec: build, run, test, check (self-contained, no clang needed)" ;;
    std)       echo "Standard library   the default pieces (needed by most programs)" ;;
    community) echo "Community pieces   extra pieces declared in [dependencies]" ;;
    docs)      echo "Documentation      the language book, tour and reference" ;;
    examples)  echo "Examples           sample programs" ;; esac
}
comp_default() {
  local d=""
  if [ -f "$KONFIG" ] && declare -F konfig_get >/dev/null; then d="$(konfig_get "$KONFIG" "installer.component.$1" default "")"; fi
  case "$d" in true) echo y; return ;; false) echo n; return ;; esac
  case "$1" in compiler|std|community|docs) echo y ;; *) echo n ;; esac
}
comp_present() { case "$1" in
  compiler) [ -x "$HERE/bin/kite" ] ;; std) [ -d "$HERE/pieces/std" ] ;; community) [ -d "$HERE/pieces/community" ] ;;
  docs) [ -d "$HERE/docs" ] ;; examples) [ -d "$HERE/examples" ] ;; esac; }

if [ -z "$PREFIX" ]; then
  if [ "$(id -u)" = 0 ]; then PREFIX=/usr/local; else PREFIX="${HOME:?HOME is not set}/.local"; fi
fi
case "$PREFIX" in /*) ;; *) PREFIX="$(pwd)/$PREFIX" ;; esac
SHARE="$PREFIX/share/kite"; MANIFEST="$SHARE/install-manifest.txt"

ask() { # ask "question" default(y|n|text) -> answer in $REPLY_VAL ; aborts on end of input
  local q="$1" d="$2" ans
  printf '%s ' "$q" >&2
  if ! IFS= read -r ans; then echo >&2; die "no answer (end of input): nothing was installed"; fi
  REPLY_VAL="${ans:-$d}"
}

if [ "$LIST" = 1 ]; then
  for c in "${COMP_IDS[@]}"; do
    comp_present "$c" && printf '  %-10s %s\n' "$c" "$(comp_label "$c" | sed 's/^[^ ]* *//')"
  done; exit 0
fi

# ---- uninstall ----------------------------------------------------------------------------------------------
if [ "$UNINSTALL" = 1 ]; then
  [ -f "$MANIFEST" ] || die "no Kite installation recorded in $PREFIX (missing $MANIFEST)"
  say "This removes the files listed in $MANIFEST"
  if [ "$YES" != 1 ]; then ask "Continue? [y/N]" n; case "$REPLY_VAL" in y|Y|yes|YES) ;; *) say "cancelled"; exit 1 ;; esac; fi
  while IFS= read -r f; do
    case "$f" in "$PREFIX"/*) ;; *) continue ;; esac            # never touch anything outside the prefix
    [ -f "$f" ] || [ -L "$f" ] && { [ "$DRY" = 1 ] && echo "would remove $f" || rm -f -- "$f"; }
  done < "$MANIFEST"
  if [ "$DRY" != 1 ]; then
    if [ -f "$HOME/.profile" ] && grep -q '# >>> kite installer >>>' "$HOME/.profile" 2>/dev/null; then
      sed -i '/# >>> kite installer >>>/,/# <<< kite installer <<</d' "$HOME/.profile"
    fi
    find "$PREFIX/share/kite" "$PREFIX/share/doc/kite" -type d -empty -delete 2>/dev/null || true
    rm -f "$MANIFEST" "$SHARE/license-accepted"; rmdir "$SHARE" 2>/dev/null || true
  fi
  say "Kite was removed from $PREFIX"; exit 0
fi

# ---- the payload must be complete and unmodified -----------------------------------------------------------
[ -f "$HERE/LICENSE" ] || die "LICENSE is missing from the installer"
if [ -f "$HERE/SHA256SUMS" ]; then
  command -v sha256sum >/dev/null 2>&1 || die "sha256sum is needed to check the installer files"
  (cd "$HERE" && sha256sum --quiet -c SHA256SUMS) || die "the installer files do not match SHA256SUMS: the download is damaged or was modified"
fi

# ---- 1. license ----------------------------------------------------------------------------------------------
say "Kite $VERSION installer"; say
if [ "$ACCEPT" = 1 ]; then
  say "License accepted with --accept-license (see $HERE/LICENSE)."
else
  say "Kite is distributed under this license:"; say
  sed 's/^/    /' "$HERE/LICENSE"; say
  ask "Do you accept the license? Type 'yes' to accept, anything else to cancel:" no
  case "$REPLY_VAL" in yes|YES|Yes) ;; *) say "License not accepted: nothing was installed."; exit 1 ;; esac
fi

# ---- 2. what to install --------------------------------------------------------------------------------------
SELECTED=()
if [ -n "$COMPONENTS" ]; then
  IFS=',' read -r -a WANT <<< "$COMPONENTS"
  for w in "${WANT[@]}"; do
    ok=0; for c in "${COMP_IDS[@]}"; do [ "$c" = "$w" ] && ok=1; done
    [ "$ok" = 1 ] || die "unknown component: $w (try --list)"
    comp_present "$w" || die "component not in this installer: $w"
    SELECTED+=("$w")
  done
elif [ "$YES" = 1 ]; then
  for c in "${COMP_IDS[@]}"; do comp_present "$c" && [ "$(comp_default "$c")" = y ] && SELECTED+=("$c"); done
else
  say; say "What do you want to install?  (the compiler is always installed)"; say
  for c in "${COMP_IDS[@]}"; do
    comp_present "$c" || continue
    if [ "$c" = compiler ]; then SELECTED+=(compiler); say "  [x] $(comp_label "$c")  (required)"; continue; fi
    d="$(comp_default "$c")"; hint="Y/n"; [ "$d" = n ] && hint="y/N"
    ask "  Install: $(comp_label "$c")? [$hint]" "$d"
    case "$REPLY_VAL" in y|Y|yes|YES|Yes) SELECTED+=("$c") ;; esac
  done
fi
HAS_COMPILER=0; for c in "${SELECTED[@]}"; do [ "$c" = compiler ] && HAS_COMPILER=1; done
[ "$HAS_COMPILER" = 1 ] || SELECTED=(compiler "${SELECTED[@]}")

# ---- 3. where / PATH -----------------------------------------------------------------------------------------
if [ "$YES" != 1 ] && [ "$PREFIX_GIVEN" != 1 ]; then
  say; ask "Install into which directory? [$PREFIX]" "$PREFIX"
  PREFIX="$REPLY_VAL"; case "$PREFIX" in /*) ;; *) PREFIX="$(pwd)/$PREFIX" ;; esac
  SHARE="$PREFIX/share/kite"; MANIFEST="$SHARE/install-manifest.txt"
fi
if [ -z "$PATHOPT" ]; then
  if [ "$YES" = 1 ]; then PATHOPT=no; else
    ask "Add $PREFIX/bin to your PATH (in ~/.profile)? [y/N]" n
    case "$REPLY_VAL" in y|Y|yes|YES) PATHOPT=yes ;; *) PATHOPT=no ;; esac
  fi
fi

# ---- 4. summary ----------------------------------------------------------------------------------------------
say; say "Summary"; say "  prefix:      $PREFIX"
say "  components:  ${SELECTED[*]}"; say "  PATH:        $PATHOPT"
if [ "$YES" != 1 ]; then ask "Install now? [Y/n]" y; case "$REPLY_VAL" in n|N|no|NO) say "cancelled: nothing was installed"; exit 1 ;; esac; fi
[ "$DRY" = 1 ] && { say "(dry run: nothing was written)"; exit 0; }

# ---- 5. install ----------------------------------------------------------------------------------------------
if [ -f "$MANIFEST" ]; then say "A previous installation in $PREFIX is replaced."; fi
mkdir -p "$PREFIX/bin" "$SHARE" || die "cannot create $PREFIX (permission denied?)"
TMPM="$(mktemp)"; trap 'rm -f "$TMPM"' EXIT
put() { # put source destination
  local src="$1" dst="$2"
  mkdir -p "$(dirname "$dst")"; cp -p -- "$src" "$dst"; echo "$dst" >> "$TMPM"
}
putdir() { local src="$1" dst="$2"; (cd "$src" && find . -type f) | while IFS= read -r rel; do put "$src/${rel#./}" "$dst/${rel#./}"; done; }
for c in "${SELECTED[@]}"; do
  case "$c" in
    compiler)  put "$HERE/bin/kite" "$PREFIX/bin/kite"; [ -x "$HERE/bin/kitec" ] && put "$HERE/bin/kitec" "$PREFIX/bin/kitec"; chmod 755 "$PREFIX/bin/kite" ;;
    std)       putdir "$HERE/pieces/std" "$SHARE/pieces/std"; put "$HERE/pieces/REGISTRY" "$SHARE/pieces/REGISTRY" ;;
    community) putdir "$HERE/pieces/community" "$SHARE/pieces/community"; put "$HERE/pieces/REGISTRY" "$SHARE/pieces/REGISTRY" ;;
    docs)      putdir "$HERE/docs" "$PREFIX/share/doc/kite" ;;
    examples)  putdir "$HERE/examples" "$SHARE/examples" ;;
  esac
done
put "$HERE/LICENSE" "$SHARE/LICENSE"
printf 'version %s\naccepted %s\ncomponents %s\n' "$VERSION" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "${SELECTED[*]}" > "$SHARE/license-accepted"
echo "$SHARE/license-accepted" >> "$TMPM"
if [ "$PATHOPT" = yes ]; then
  touch "$HOME/.profile"
  if ! grep -q '# >>> kite installer >>>' "$HOME/.profile"; then
    printf '\n# >>> kite installer >>>\nexport PATH="%s/bin:$PATH"\n# <<< kite installer <<<\n' "$PREFIX" >> "$HOME/.profile"
  fi
fi
echo "$MANIFEST" >> "$TMPM"
sort -u "$TMPM" > "$MANIFEST"
say; say "Kite $VERSION is installed in $PREFIX"
if [ "$PATHOPT" = no ]; then say "Add this to your PATH to use it:  export PATH=\"$PREFIX/bin:\$PATH\""; fi
say "Try:  kite init hello && cd hello && kite run"
say "Remove it later with:  $0 --uninstall --prefix $PREFIX"
