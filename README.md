# Antigravity APT Repository

Osobný automatizovaný APT repozitár pre **Google Antigravity App** (`.deb` pre `amd64`), ktorý denne sleduje oficiálne vydania na `https://antigravity.google/docs/getting-started.md`, zabalí ich do `.deb` balíka a publikuje GPG-podpísaný APT repozitár cez GitHub Releases.

## Inštalácia na Ubuntu / Debian

```bash
sudo mkdir -p /etc/apt/keyrings
sudo curl -fsSL https://raw.githubusercontent.com/lmolent/antigravity-apt/main/antigravity.gpg -o /etc/apt/keyrings/antigravity.gpg
sudo curl -fsSL https://raw.githubusercontent.com/lmolent/antigravity-apt/main/antigravity.sources -o /etc/apt/sources.list.d/antigravity.sources

sudo apt update
sudo apt install antigravity
```

## Aktualizácia

```bash
sudo apt update && sudo apt upgrade
```
