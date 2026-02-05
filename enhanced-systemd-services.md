# Enhanced Systemd Service Configurations

## 1. Clawdbot Gateway (myserverbot)

Create/update: `~/.config/systemd/user/clawdbot-gateway.service`

```ini
[Unit]
Description=Clawdbot Gateway (myserverbot)
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=/usr/bin/node /usr/lib/node_modules/clawdbot/dist/entry.js gateway --port 18789
Restart=always
RestartSec=5
StartLimitBurst=5
StartLimitIntervalSec=60
WatchdogSec=120
Environment="NODE_ENV=production"
Environment="CLAWDBOT_GATEWAY_PORT=18789"

# Memory limits to prevent runaway
MemoryMax=2G
MemoryHigh=1.5G

# Auto-restart on memory pressure
OOMPolicy=restart

[Install]
WantedBy=default.target
```

## 2. OpenClaw Gateway (innocoder)

Create/update: `~/.config/systemd/user/openclaw-gateway.service`

```ini
[Unit]
Description=OpenClaw Gateway (innocoder)
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=/usr/bin/node /usr/lib/node_modules/openclaw/dist/entry.js gateway --port 18790
Restart=always
RestartSec=5
StartLimitBurst=5
StartLimitIntervalSec=60
WatchdogSec=120
Environment="NODE_ENV=production"
Environment="OPENCLAW_GATEWAY_PORT=18790"

MemoryMax=2G
MemoryHigh=1.5G
OOMPolicy=restart

[Install]
WantedBy=default.target
```

## 3. InnovateHub Bot (Claude Code wrapper)

Create: `/etc/systemd/system/innovatehubph-bot.service`

```ini
[Unit]
Description=InnovateHub PH Bot (Claude Code CLI)
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=root
WorkingDirectory=/srv/apps/innovatehubph-bot
ExecStart=/usr/bin/node index.js
Restart=always
RestartSec=10
StartLimitBurst=3
StartLimitIntervalSec=300
Environment="NODE_ENV=production"

[Install]
WantedBy=multi-user.target
```

## Quick Setup Commands

```bash
# Enable watchdog
chmod +x /srv/apps/ai-watchdog/watchdog.sh
systemctl daemon-reload
systemctl enable ai-watchdog
systemctl start ai-watchdog

# Check watchdog status
systemctl status ai-watchdog
journalctl -u ai-watchdog -f

# Reload user services (for clawdbot/openclaw)
systemctl --user daemon-reload
systemctl --user enable clawdbot-gateway
systemctl --user enable openclaw-gateway
```

## Best Practices Applied

1. **Restart=always** - Auto-restart on any exit
2. **RestartSec=5** - Wait 5 seconds before restart
3. **StartLimitBurst/IntervalSec** - Prevent restart loops
4. **WatchdogSec** - Systemd kills if no heartbeat
5. **MemoryMax/OOMPolicy** - Handle memory issues
6. **Multi-layer protection** - Systemd + Watchdog script
