# Websmedjan Bokföring

Websmedjans egen version av [NONOX](https://github.com/STAFE-GROUP-AB/nonox), fri programvara under AGPL-3.0.
Körs på `https://bokforing.websmedjan.se` (Contabo-VPS med Plesk).

## Grenar och remotes

| Namn | Vad |
| --- | --- |
| `origin` | `JohanWebsmedjan/bokforing`, vårt repo |
| `upstream` | `STAFE-GROUP-AB/nonox`, originalet |
| `main` | Det som körs på servern: NONOX plus våra ändringar |

## Våra ändringar mot NONOX

Håll listan aktuell. Ju färre ändringar i NONOX egna filer, desto enklare blir uppdateringarna.

| Fil | Ändring |
| --- | --- |
| `resources/views/components/start-layout.blade.php` | Websmedjans färger, typsnitt, W-märke och texter på start- och inloggningssidor |
| `resources/views/partials/favicon.blade.php` | W-märket som favicon, appnamn och temafärg |
| `resources/views/start/partials/cookie-banner.blade.php` | Rubriken "Cookies på Websmedjan Bokföring" |
| `public/brand/websmedjan-mark.svg` | Ny fil: W-märket |
| `public/.htaccess` | Ny fil: Laravels omskrivningsregler, behövs för Apache i Plesk |
| `scripts/websmedjan/` | Ny mapp: våra driftskript |

Egna funktioner byggs som en egen modul i `app/Modules/Websmedjan` och kopplas in med en rad i `bootstrap/providers.php`.
Ändras något i NONOX egna filer: håll det litet, märk raden med `Websmedjan:` i en kommentar och lägg till den i tabellen ovan.

## Hämta nytt från NONOX

På utvecklingsdatorn (eller be Claude göra det):

```bash
git fetch upstream
git switch -c uppdatera-nonox origin/main
git merge upstream/main        # löser eventuella konflikter
# granska nyheterna: nya externa anrop, telemetri, ändrade migreringar
git switch main && git merge --ff-only uppdatera-nonox && git push
```

Gör det gärna en gång i månaden. Små sammanslagningar är lättare än stora.

## Driftsätta på servern

```bash
cd /var/www/vhosts/websmedjan.se/bokforing.websmedjan.se
bash scripts/websmedjan/uppdatera.sh
```

Skriptet tar en säkerhetskopia av databasen och `.env` till `~/websmedjan-backup/`, hämtar `main`, kör Composer, migreringar och frontendbygget, rensar cachen och rättar ägarskapet.
Det avbryter om någon har ändrat filer direkt på servern, så att inget skrivs över.

## Koppla servern (en gång)

Om servern installerades utan Git:

```bash
cd /var/www/vhosts/websmedjan.se/bokforing.websmedjan.se
cp -a . ~/websmedjan-backup/fore-git-$(date +%Y%m%d)      # hela mappen, för säkerhets skull
git init -b main
git remote add origin https://github.com/JohanWebsmedjan/bokforing.git
git fetch origin main
git reset --hard origin/main      # .env, vendor/, node_modules/ och storage/ är ignorerade och rörs inte
chown -R "$(stat -c %U artisan)":psacln .
bash scripts/websmedjan/uppdatera.sh
```

Repot är publikt, så servern kan hämta utan inloggning. Servern ska bara hämta, aldrig pusha.

## Utseende

Färger och typsnitt kommer från Websmedjans designmanual: linne `#F7F3EC`, smide `#211C18`, glöd `#A84A22` (mörkt läge `#E4895A`), skog `#3D5B47`, fel `#A3302B`.
Inne i appen sätts färger och logga per företag under Inställningar → Varumärke (accent `#A84A22`, huvudfärg `#211C18`).
