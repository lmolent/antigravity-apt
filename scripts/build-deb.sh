#!/usr/bin/env bash
set -euo pipefail

DOCS_URL="https://antigravity.google/docs/getting-started.md"
OUT_DIR="${1:-repo}"
FORCE="${FORCE:-0}"

echo "Checking latest Antigravity App release from $DOCS_URL..."
DOWNLOAD_URL=$(curl -fsSL "$DOCS_URL" | grep -oE 'https://storage\.googleapis\.com/antigravity-public/antigravity-hub/[0-9]+\.[0-9]+\.[0-9]+-[0-9]+/linux-x64/Antigravity\.tar\.gz' | head -n1)

if [[ -z "$DOWNLOAD_URL" ]]; then
  echo "ERROR: Could not find Linux x64 Antigravity.tar.gz URL in $DOCS_URL" >&2
  exit 1
fi

# Extract semver and build id: e.g. 2.36.0-5596661662220288 -> 2.36.0+5596661662220288
RAW_VER=$(echo "$DOWNLOAD_URL" | sed -E 's|.*/antigravity-hub/([^/]+)/linux-x64/.*|\1|')
SEMVER="${RAW_VER%%-*}"
BUILD_ID="${RAW_VER#*-}"
DEB_VERSION="${SEMVER}+${BUILD_ID}"
DEB_NAME="antigravity_${DEB_VERSION}_amd64.deb"

echo "Latest upstream version: $DEB_VERSION"
echo "Download URL: $DOWNLOAD_URL"

if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
  echo "deb_version=$DEB_VERSION" >> "$GITHUB_OUTPUT"
  echo "deb_name=$DEB_NAME" >> "$GITHUB_OUTPUT"
fi

# Check if already published in apt-repo release
if [[ "$FORCE" != "1" ]] && command -v gh >/dev/null 2>&1; then
  if gh release view apt-repo --json assets -q '.assets[].name' 2>/dev/null | grep -qxF "$DEB_NAME"; then
    echo "Package $DEB_NAME is already published in apt-repo. Skipping build."
    if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
      echo "up_to_date=true" >> "$GITHUB_OUTPUT"
    fi
    exit 0
  fi
fi

if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
  echo "up_to_date=false" >> "$GITHUB_OUTPUT"
fi

WORKDIR=$(mktemp -d)
trap 'rm -rf "$WORKDIR"' EXIT

echo "Downloading $DOWNLOAD_URL..."
curl -fsSL "$DOWNLOAD_URL" -o "$WORKDIR/Antigravity.tar.gz"

mkdir -p "$WORKDIR/extract"
tar -xzf "$WORKDIR/Antigravity.tar.gz" -C "$WORKDIR/extract"

# Locate directory containing the main binary.
# Upstream renamed the binary from 'antigravity' to 'antigravity-app' in 2.42.0.
APP_BIN=""
for name in antigravity antigravity-app; do
  found=$(find "$WORKDIR/extract" -maxdepth 3 -type f -name "$name" | head -n1)
  if [[ -n "$found" ]]; then
    APP_BIN="$found"
    break
  fi
done
if [[ -z "$APP_BIN" || ! -f "$APP_BIN" ]]; then
  echo "ERROR: Could not locate 'antigravity'/'antigravity-app' binary inside extracted archive." >&2
  exit 1
fi
APP_SRC=$(dirname "$APP_BIN")
APP_BIN_NAME=$(basename "$APP_BIN")
echo "Found app binary: $APP_SRC/$APP_BIN_NAME"

PKG="$WORKDIR/pkg"
mkdir -p \
  "$PKG/DEBIAN" \
  "$PKG/opt/antigravity" \
  "$PKG/usr/bin" \
  "$PKG/usr/share/applications" \
  "$PKG/usr/share/doc/antigravity" \
  "$PKG/usr/share/icons/hicolor/192x192/apps" \
  "$PKG/usr/share/pixmaps"

cp -a "$APP_SRC"/. "$PKG/opt/antigravity/"

if [[ -f "$PKG/opt/antigravity/chrome-sandbox" ]]; then
  chmod 4755 "$PKG/opt/antigravity/chrome-sandbox"
fi

ln -s "/opt/antigravity/$APP_BIN_NAME" "$PKG/usr/bin/antigravity"

cp assets/antigravity.png "$PKG/usr/share/icons/hicolor/192x192/apps/antigravity.png"
cp assets/antigravity.png "$PKG/usr/share/pixmaps/antigravity.png"

cat > "$WORKDIR/changelog.Debian" <<EOF
antigravity (${DEB_VERSION}) unstable; urgency=medium

  * Automated package build from official upstream release ${SEMVER} (build ${BUILD_ID}).
  * Upstream release notes: https://antigravity.google/docs/changelog

 -- lmolent <lmolent@users.noreply.github.com>  $(date -R)
EOF
gzip -9nc "$WORKDIR/changelog.Debian" > "$PKG/usr/share/doc/antigravity/changelog.Debian.gz"
chmod 0644 "$PKG/usr/share/doc/antigravity/changelog.Debian.gz"

cat > "$PKG/usr/share/applications/antigravity.desktop" <<'EOF'
[Desktop Entry]
Name=Antigravity
Comment=Google Antigravity AI Agent Platform
GenericName=AI Development Platform
Exec=/usr/bin/antigravity %U
Icon=antigravity
Type=Application
StartupNotify=true
StartupWMClass=Antigravity
Categories=Development;IDE;
MimeType=x-scheme-handler/antigravity;
EOF

INSTALLED_SIZE=$(du -sk "$PKG/opt" "$PKG/usr" | awk '{sum += $1} END {print sum}')

cat > "$PKG/DEBIAN/control" <<EOF
Package: antigravity
Version: ${DEB_VERSION}
Section: devel
Priority: optional
Architecture: amd64
Installed-Size: ${INSTALLED_SIZE}
Maintainer: lmolent <lmolent@users.noreply.github.com>
Homepage: https://antigravity.google
Depends: libgtk-3-0, libnotify4, libnss3, libxss1, libxtst6, xdg-utils, libatspi2.0-0, libuuid1, libsecret-1-0, libasound2t64 | libasound2
Description: Google Antigravity AI Agent Platform
 Desktop application for Google Antigravity, packaged from official
 upstream Linux x64 releases.
EOF

cat > "$PKG/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
if [ -f /opt/antigravity/chrome-sandbox ]; then
  chown root:root /opt/antigravity/chrome-sandbox || true
  chmod 4755 /opt/antigravity/chrome-sandbox || true
fi
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database -q /usr/share/applications || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -q /usr/share/icons/hicolor || true
fi
EOF
chmod 0755 "$PKG/DEBIAN/postinst"

mkdir -p "$OUT_DIR"
dpkg-deb --root-owner-group -Zxz --build "$PKG" "$OUT_DIR/$DEB_NAME"
echo "Built $OUT_DIR/$DEB_NAME"
