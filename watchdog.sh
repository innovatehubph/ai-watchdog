#!/bin/bash
# AI Brotherhood Watchdog - Auto-recovery for all AI services
# Location: /srv/apps/ai-watchdog/watchdog.sh

LOG_FILE="/var/log/ai-watchdog.log"
TELEGRAM_BOT_TOKEN="6833498719:AAF3ZVhGIp3YmqX9ZISDMoS7QFpUbJAzZeU"
ALERT_CHAT_ID="1104423387"  # Boss Marc

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

send_alert() {
    local message="🚨 *AI Watchdog Alert*%0A%0A$1"
    curl -s "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage?chat_id=${ALERT_CHAT_ID}&text=${message}&parse_mode=Markdown" > /dev/null 2>&1
}

check_service() {
    local name="$1"
    local check_cmd="$2"
    local restart_cmd="$3"
    local max_retries=3
    
    if ! eval "$check_cmd" > /dev/null 2>&1; then
        log "⚠️  $name is DOWN - attempting recovery..."
        
        for i in $(seq 1 $max_retries); do
            log "   Attempt $i/$max_retries: Restarting $name..."
            eval "$restart_cmd" 2>&1
            sleep 10
            
            if eval "$check_cmd" > /dev/null 2>&1; then
                log "✅ $name recovered successfully"
                send_alert "✅ *$name* recovered after $i attempt(s)"
                return 0
            fi
        done
        
        log "❌ $name failed to recover after $max_retries attempts"
        send_alert "❌ *$name* FAILED to recover after $max_retries attempts!%0AManual intervention required."
        return 1
    fi
    return 0
}

# Health check functions
check_clawdbot() {
    curl -s --max-time 10 "http://127.0.0.1:18789/health" | grep -q "ok" 2>/dev/null || \
    curl -s --max-time 10 "http://127.0.0.1:18789/" > /dev/null 2>&1
}

check_openclaw() {
    curl -s --max-time 10 "http://127.0.0.1:18790/health" | grep -q "ok" 2>/dev/null || \
    curl -s --max-time 10 "http://127.0.0.1:18790/" > /dev/null 2>&1
}

check_innovatehub_bot() {
    # Justin Smith runs via bantay-bot PM2 app
    pm2 show bantay-bot 2>/dev/null | grep -q "online"
}

# Restart functions
restart_clawdbot() {
    clawdbot gateway restart 2>&1 || systemctl --user restart clawdbot-gateway
}

restart_openclaw() {
    openclaw gateway restart 2>&1 || systemctl --user restart openclaw-gateway
}

restart_innovatehub_bot() {
    # Justin Smith runs via bantay-bot PM2 app
    pm2 restart bantay-bot 2>/dev/null
}

# Main watchdog loop
log "=========================================="
log "🐕 AI Brotherhood Watchdog Starting..."
log "=========================================="

while true; do
    # Check Clawdbot (myserverbot)
    check_service "Clawdbot (myserverbot)" "check_clawdbot" "restart_clawdbot"
    
    # Check OpenClaw (innocoder)
    check_service "OpenClaw (innocoder)" "check_openclaw" "restart_openclaw"
    
    # InnovateHub Bot (Justin Smith) - SKIP: Managed by myserverbot's justin-watchdog.timer
    # check_service "InnovateHub Bot (Justin)" "check_innovatehub_bot" "restart_innovatehub_bot"
    
    # Check PM2 apps
    pm2 ping > /dev/null 2>&1 || pm2 resurrect 2>/dev/null
    
    # Check Docker containers
    for container in pm-backend pm-frontend pm-postgres pareng-boyong n8n; do
        if docker ps --format '{{.Names}}' | grep -q "^${container}$"; then
            health=$(docker inspect --format='{{.State.Health.Status}}' "$container" 2>/dev/null)
            if [[ "$health" == "unhealthy" ]]; then
                log "⚠️  Docker container $container is unhealthy - restarting..."
                docker restart "$container"
                send_alert "🐳 Docker container *$container* was unhealthy and restarted"
            fi
        fi
    done
    
    sleep 60  # Check every minute
done
