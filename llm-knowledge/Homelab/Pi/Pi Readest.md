---
type: projekt
tags: [homelab, raspberry-pi, readest, ebook, docker, supabase]
status: laufend
updated: 2026-11-28
---

# Readest auf dem Pi

Ziel: Selbstgehosteter E-Book-Reader mit Sync (Readest, https://github.com/readest/readest). Läuft als Docker-Stack auf dem Pi, nur im LAN, eingebunden in Backup und Monitoring.

## Stand (2026-11-28)

- Stack liegt unter `~/apps/readest/` (`docker-compose.yaml`, `.env`, `volumes/`), wie die anderen Stacks
- Laufend: `readest-client`, `readest-storage`, `supabase-db`, `supabase-kong`, `supabase-auth`, `supabase-rest`
- Web-App: http://192.168.178.52:3001 (HTTP 200)
- API: http://192.168.178.52:8100 (Auth-Health HTTP 200)
- Bucket `readest-files` auf dem Storage angelegt
- Migrationen: alle 36 eingespielt (Ledger `readest_meta.migrations`)
- Storage-Wechsel: MinIO-Images von quay.io sind anonym nicht ladbar. Stattdessen **SeaweedFS** (`chrislusf/seaweedfs`), S3 auf Port 9010. Dazu gehört ein Bucket-Anlegen per `weed shell`, weil der `aws-cli`-Container auf dem Pi nicht startet.

## Ausgangslage

- Pi: Debian 13 (trixie), aarch64, 7,6 GiB RAM, 197 GB frei, Docker 29.10, Compose v5.8
- Das Repo liefert ein offizielles Setup in `docker/compose.yaml` mit `docker/.env.example` (Basis für den Stack, ports angepasst)
- Der Stack besteht aus Containern: `db` (Supabase-Postgres), `kong`, `auth` (GoTrue), `rest` (PostgREST), `storage` (SeaweedFS), `client` (Web-App, `ghcr.io/readest/readest`)
- Images für arm64 verfügbar (geprüft für Readest, Postgres, Kong, GoTrue, PostgREST, SeaweedFS)
- Ressourcen sind kein Engpass
- Belegte Ports: 53, 80, 443, 853 (AdGuard), 3000 (AdGuard), 3552, 8000 (Paperless), 9443 (Portainer), 19999, 61208
- Frei geprüft: 3001, 8100, 9010, 9011

## Port-Plan

| Dienst | Port | Hinweis |
|---|---|---|
| Web-App (`client`) | 3001 | 3000 ist AdGuard |
| Kong (Supabase-API) | 8100 | 8000 ist Paperless |
| MinIO API | 9010 | nicht 9000, das ist für [[Pi Mealie]] reserviert |
| MinIO Konsole | 9011 | |

## Zielbild

- Verzeichnis `~/docker/readest/` mit `compose.yaml` und `.env`
- Daten als Docker-Volumes `db-data`, `minio-data`, `db-config`
- Zugriff nur im LAN per HTTP, später optional über Reverse Proxy mit TLS
- Keine Ports nach außen ohne bewusste Entscheidung
- Backup: Volumes `db-data` und `minio-data` per restic, `.env` separat sichern
- Monitoring: HTTP-Check auf `http://<pi>:3001` in [[Pi Uptime Kuma]]

## Vorbereitung und Secrets

- `POSTGRES_PASSWORD`, `JWT_SECRET`, `MINIO_ROOT_PASSWORD` zufällig erzeugen
- `ANON_KEY` und `SERVICE_ROLE_KEY` als JWTs aus dem `JWT_SECRET` erzeugen (Anleitung im Repo)
- Secrets nur in der `.env` auf dem Pi, nicht in Notizen, Chat oder Git
- `.env` in die Backup-Sicherung aufnehmen, sonst gehen die Keys bei einem Verlust verloren

## Wichtige `.env`-Werte

- `HOST_IP=192.168.178.52`
- `KONG_HTTP_PORT=8100`
- `SITE_URL=http://192.168.178.52:3001`
- `API_EXTERNAL_URL` und `SUPABASE_PUBLIC_URL` auf die Kong-Adresse (`http://192.168.178.52:8100`)
- `S3_PUBLIC_ENDPOINT=http://192.168.178.52:9010`
- `SELF_HOSTED=true`
- MinIO-Ports in der Compose-Datei auf 9010 und 9011 umbiegen

## Phasen

### Phase 0 – Vorbereitung
- [ ] Repo klonen nach `~/docker/readest/`, nur `docker/` nutzen
- [ ] `.env` aus `.env.example` erzeugen, Secrets generieren
- [ ] Port-Plan in `.env` und Compose-Datei eintragen
- [ ] Image-Tags festlegen (kein `latest`), Stand des Repos notieren
- [ ] MinIO-Image auf arm64 prüfen

### Phase 1 – Installation
- [ ] `docker compose up -d`, dann `docker compose ps`
- [ ] Logs von `db`, `kong`, `auth` und `client` prüfen
- [ ] `http://192.168.178.52:3001` öffnen, Konto anlegen
- [ ] Testen: EPUB hochladen, lesen, Lesestand synchronisieren

### Phase 2 – Backup
- [ ] Volumes `db-data` und `minio-data` in das restic-Skript aufnehmen (siehe [[Pi Backup-Migration Restic]])
- [ ] `.env` gesichert ablegen
- [ ] Restore-Test: Datenbank-Dump in eine Test-Instanz einspielen

### Phase 3 – Monitoring
- [ ] HTTP-Monitor auf Port 3001 in Uptime Kuma anlegen

### Phase 4 – Pflege
- [ ] Upstream-Änderungen prüfen, bevor Image-Tags angehoben werden
- [ ] Container-Logs regelmäßig kontrollieren

## Risiken

- Acht Container und eine Supabase-kompatible Datenbank, deutlich mehr Aufwand als ein Einzelcontainer
- Upstream ist aktiv entwickelt, Compose-Datei und Variablen können sich ändern
- Ohne HTTPS nur im LAN nutzbar; Port 443 ist von AdGuard belegt
- `NEXT_PUBLIC_*`-Variablen sind im Browser sichtbar, dort dürfen keine echten Geheimnisse stehen

## Offene Entscheidungen

- Nur LAN oder auch Zugriff von unterwegs (über WireGuard der FRITZ!Box oder Reverse Proxy mit TLS)?
- Mehrere Nutzer im Haushalt, oder nur ein Konto?
- Image-Tag: aktuelles Release oder Stand vom Repo-Head?

## Verweise

- [[Pi Setup-Übersicht]]
- [[Pi Backup-Migration Restic]]
- [[Pi Uptime Kuma]]
- [[Pi Reverse Proxy]]
- [[Pi Mealie]]
