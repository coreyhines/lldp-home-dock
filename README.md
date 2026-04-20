# lldp-home-dock

Run `lldpd` on macOS only when a trusted home dock/network policy matches.

This project installs a root LaunchDaemon that periodically checks your wired interface and:

- starts `lldpd` when your policy matches
- stops `lldpd` when it does not

It is designed so `lldpcli show neighbors` works with Homebrew's default socket.

## Why this exists

Some users want LLDP TX on a known home dock/switch, but do not want to advertise LLDP on other wired networks.

## Files

- `templates/lldp-home-dock.conf` - policy config template
- `scripts/lldp-home-dock.sh` - policy controller script
- `templates/com.example.lldp-home-dock.plist` - LaunchDaemon template
- `install.sh` - install and enable daemon
- `uninstall.sh` - disable and remove daemon

## Requirements

- macOS
- Homebrew `lldpd` installed (`/opt/homebrew/sbin/lldpd`)
- `sudo` access

## Configure

Edit values in `templates/lldp-home-dock.conf` before install:

- `DOCK_INTERFACE` (example: `en8`)
- `DOCK_MAC` (your dock NIC MAC)
- `HOME_IPV4_PREFIX` (example: `10.0.2.`)
- `HOME_GATEWAY` (example: `10.0.2.1`)

## Install

```bash
./install.sh
```

This installs:

- `/usr/local/etc/lldp-home-dock/lldp-home-dock.conf`
- `/usr/local/sbin/lldp-home-dock.sh`
- `/Library/LaunchDaemons/com.example.lldp-home-dock.plist`

## Verify

```bash
sudo launchctl print system/com.example.lldp-home-dock
lldpcli show neighbors
sudo tail -n 50 /var/log/lldp-home-dock.log
```

## Tune policy

After editing `/usr/local/etc/lldp-home-dock/lldp-home-dock.conf`:

```bash
sudo launchctl kickstart -k system/com.example.lldp-home-dock
```

## Uninstall

```bash
./uninstall.sh
```

