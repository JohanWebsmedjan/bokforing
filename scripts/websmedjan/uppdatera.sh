#!/bin/bash
# Websmedjan Bokföring: driftsätter senaste versionen från JohanWebsmedjan/bokforing (grenen main).
# Kör på servern i NONOX-mappen:  bash scripts/websmedjan/uppdatera.sh
# Rör aldrig .env, storage/ eller databasens innehåll (förutom migreringar).
set -euo pipefail

APP_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$APP_DIR"
PHP=${PHP:-/opt/plesk/php/8.4/bin/php}
COMPOSER=${COMPOSER:-/usr/lib/plesk-9.0/composer.phar}
OWNER="$(stat -c %U artisan)"
BACKUP_DIR=${BACKUP_DIR:-$HOME/websmedjan-backup}
STAMP="$(date +%Y%m%d-%H%M%S)"

[ -f artisan ] && [ -f .env ] || { echo "Hittar inte NONOX här ($APP_DIR)."; exit 1; }
git rev-parse --git-dir >/dev/null 2>&1 || { echo "Mappen är inte kopplad till Git än. Se WEBSMEDJAN.md, avsnittet 'Koppla servern'."; exit 1; }

echo "== 1/6 Säkerhetskopia av databasen och .env"
mkdir -p "$BACKUP_DIR"
DB=$(grep -E '^DB_DATABASE=' .env | cut -d= -f2- | tr -d '"')
DBU=$(grep -E '^DB_USERNAME=' .env | cut -d= -f2- | tr -d '"')
DBP=$(grep -E '^DB_PASSWORD=' .env | cut -d= -f2- | tr -d '"')
DBH=$(grep -E '^DB_HOST=' .env | cut -d= -f2- | tr -d '"')
PGPASSWORD="$DBP" pg_dump -h "${DBH:-localhost}" -U "$DBU" -Fc "$DB" > "$BACKUP_DIR/nonox-$STAMP.dump"
cp .env "$BACKUP_DIR/env-$STAMP"
echo "   $BACKUP_DIR/nonox-$STAMP.dump"

echo "== 2/6 Hämtar koden"
if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
  echo "Det finns ändringar direkt på servern som inte ligger i Git:"; git status --short --untracked-files=no
  echo "Avbryter så att inget skrivs över. Lägg ändringarna i repot först."; exit 1
fi
FROM=$(git rev-parse --short HEAD)
git fetch origin main
git merge --ff-only origin/main
TO=$(git rev-parse --short HEAD)
echo "   $FROM -> $TO"

echo "== 3/6 PHP-paket"
$PHP "$COMPOSER" install --no-dev --optimize-autoloader --no-interaction

echo "== 4/6 Databasmigreringar"
$PHP artisan migrate --force

echo "== 5/6 Frontend"
if command -v npm >/dev/null; then npm ci --no-audit --no-fund && npm run build; else echo "   npm saknas, hoppar över (slå på Node.js i Plesk)"; fi

echo "== 6/6 Cache och rättigheter"
$PHP artisan config:cache
$PHP artisan route:cache || true
$PHP artisan view:clear
chown -R "$OWNER":psacln storage bootstrap/cache public/build 2>/dev/null || true

echo "Klart. Version: $(git log -1 --format='%h %s')"
