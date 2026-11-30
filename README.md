# Antigravity APT Repository

Automated personal APT repository for **Google Antigravity App** (`.deb` for `amd64`) and **Antigravity Profile Manager** (`antigravity-profile-manager`).  
GitHub Actions checks for new upstream releases daily at `https://antigravity.google/docs/getting-started.md`, packages them into `.deb` archives, and publishes a GPG-signed flat APT repository via GitHub Releases.

## Packages

- **`antigravity`** (`amd64`) — Official Google Antigravity App packaged into `/opt/antigravity` with `/usr/bin/antigravity`, desktop entry, icon, `antigravity://` OAuth URI handler, and `chrome-sandbox` permissions (`04755`).
- **`antigravity-profile-manager`** (`all`) — GNOME/Zenity GUI (`antigravity-profiles`) to create, launch, and delete isolated Antigravity profiles (including a `bubblewrap` sandbox mode that hides your real `$HOME` and exposes only selected folders) with custom badged icons and `.desktop` launchers.

## Installation (Ubuntu / Debian)

```bash
sudo mkdir -p /etc/apt/keyrings
sudo curl -fsSL https://github.com/lmolent/antigravity-apt/releases/download/apt-repo/antigravity.gpg -o /etc/apt/keyrings/antigravity.gpg
sudo curl -fsSL https://raw.githubusercontent.com/lmolent/antigravity-apt/main/antigravity.sources -o /etc/apt/sources.list.d/antigravity.sources

sudo apt update
sudo apt install antigravity antigravity-profile-manager
```

## Updating

```bash
sudo apt update && sudo apt upgrade
```
