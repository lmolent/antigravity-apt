#!/usr/bin/env bash
set -euo pipefail

OUT_DIR="${1:-repo}"
VERSION="1.1.1"
DEB_NAME="antigravity-profile-manager_${VERSION}_all.deb"

WORKDIR=$(mktemp -d)
trap 'rm -rf "$WORKDIR"' EXIT

PKG="$WORKDIR/pkg"
mkdir -p \
  "$PKG/DEBIAN" \
  "$PKG/usr/bin" \
  "$PKG/usr/share/applications" \
  "$PKG/usr/share/doc/antigravity-profile-manager" \
  "$PKG/usr/share/icons/hicolor/192x192/apps"

cp profile-manager/antigravity-profiles "$PKG/usr/bin/antigravity-profiles"
chmod 0755 "$PKG/usr/bin/antigravity-profiles"

gzip -9nc profile-manager/changelog > "$PKG/usr/share/doc/antigravity-profile-manager/changelog.Debian.gz"
chmod 0644 "$PKG/usr/share/doc/antigravity-profile-manager/changelog.Debian.gz"

cp assets/antigravity.png "$PKG/usr/share/icons/hicolor/192x192/apps/antigravity-profile-manager.png"

cat > "$PKG/usr/share/applications/antigravity-profile-manager.desktop" <<'EOF'
[Desktop Entry]
Name=Antigravity Profile Manager
Comment=Manage profiles and launchers for Google Antigravity
Exec=/usr/bin/antigravity-profiles
Icon=antigravity-profile-manager
Type=Application
Terminal=false
Categories=Development;Utility;
EOF

INSTALLED_SIZE=$(du -sk "$PKG/usr" | awk '{sum += $1} END {print sum}')

cat > "$PKG/DEBIAN/control" <<EOF
Package: antigravity-profile-manager
Version: ${VERSION}
Section: utils
Priority: optional
Architecture: all
Installed-Size: ${INSTALLED_SIZE}
Maintainer: lmolent <lmolent@users.noreply.github.com>
Homepage: https://github.com/lmolent/antigravity-apt
Depends: zenity, imagemagick, dbus-daemon | dbus, desktop-file-utils, bubblewrap
Recommends: antigravity
Description: GNOME profile manager for Google Antigravity
 Zenity-based GUI to create, launch, and delete isolated Google Antigravity
 profiles with custom badged icons and desktop launchers.
EOF

cat > "$PKG/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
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
