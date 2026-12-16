#!/bin/bash
# sample_deploy.sh - automatische deployment van sample_app in Docker
# Start vanuit de map ~/sample_deployment
set -e
set -o pipefail

REPO_URL="https://github.com/DThorrr/sample-deployment.git"
BASE_DIR="$HOME/sample_deployment"
APP_DIR="$BASE_DIR/sample-deployment"
IMAGE="sample_deployment_image"
CONTAINER="sample_deployment_container"
LOG="$BASE_DIR/sample_deploy_log"
PORT=5555          # poort op de LABVM
APP_PORT=5050      # poort van sample_app in de container

mkdir -p "$BASE_DIR"
cd "$BASE_DIR"

# 6. datum, tijd en andere info bovenaan het log
echo "===== Deployment gestart: $(date '+%Y-%m-%d %H:%M:%S') =====" | tee "$LOG"
echo "Host: $(hostname)   Gebruiker: $(whoami)   IP: $(hostname -I)" | tee -a "$LOG"
docker --version | tee -a "$LOG"

# 1. bestanden van GitHub halen
echo "--- 1. Bestanden ophalen van GitHub" | tee -a "$LOG"
rm -rf "$APP_DIR"
git clone "$REPO_URL" "$APP_DIR" 2>&1 | tee -a "$LOG"
cd "$APP_DIR"
echo "Commit: $(git log -1 --oneline)" | tee -a "$LOG"

# 2. controle: is er een correcte Dockerfile?
echo "--- 2. Dockerfile controleren" | tee -a "$LOG"
for f in Dockerfile sample_app.py templates/index.html static/style.css; do
    if [ ! -e "$f" ]; then
        echo "FOUT: $f ontbreekt" | tee -a "$LOG"
        exit 1
    fi
done
cat Dockerfile | tee -a "$LOG"

# vorige container stoppen (verdwijnt vanzelf door --rm)
docker stop "$CONTAINER" > /dev/null 2>&1 && sleep 2 || true

# 3. nieuw image bouwen
echo "--- 3. Image $IMAGE bouwen" | tee -a "$LOG"
docker build -t "$IMAGE" . 2>&1 | tee -a "$LOG"

# 4. container starten, --rm: verdwijnt als hij stopt
echo "--- 4. Container $CONTAINER starten" | tee -a "$LOG"
docker run -d --rm -p "$PORT:$APP_PORT" --name "$CONTAINER" "$IMAGE" | tee -a "$LOG"
sleep 3

# 5. app testen en info over image en container in het log
echo "--- 5. Test en info" | tee -a "$LOG"
RESPONSE=$(curl -s "http://127.0.0.1:$PORT/" || true)
echo "$RESPONSE" | tee -a "$LOG"
if [[ "$RESPONSE" == *"Called via IP Gateway"* ]]; then
    echo "TEST GESLAAGD: de app antwoordt op poort $PORT" | tee -a "$LOG"
else
    echo "TEST MISLUKT: geen antwoord op poort $PORT" | tee -a "$LOG"
fi
echo "Image:" | tee -a "$LOG"
docker image ls "$IMAGE" | tee -a "$LOG"
echo "Container:" | tee -a "$LOG"
docker ps --filter "name=$CONTAINER" | tee -a "$LOG"
echo "IP-adres container: $(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$CONTAINER")" | tee -a "$LOG"
echo "Logs van de app:" | tee -a "$LOG"
docker logs "$CONTAINER" 2>&1 | tee -a "$LOG"

echo "===== Deployment klaar: $(date '+%Y-%m-%d %H:%M:%S') =====" | tee -a "$LOG"
echo "Log: $LOG"
