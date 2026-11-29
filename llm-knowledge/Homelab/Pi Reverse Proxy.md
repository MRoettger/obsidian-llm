---
type: projekt
tags: [homelab, raspberry-pi, traefik, https, letsencrypt, reverse-proxy]
status: geplant
updated: 2026-11-27
---

# Reverse Proxy mit HTTPS auf dem Pi

Ziel: Alle Dienste über HTTPS mit gültigem Let's-Encrypt-Zertifikat erreichen, ohne offene Ports ins Internet. Gewählt: **Traefik** mit DNS-01-Challenge.

## Entscheidung

- **Traefik** statt Nginx Proxy Manager. Begründung:
  - Routing steht als Labels in der jeweiligen Compose-Datei, dadurch versionierbar und zusammen mit dem Dienst nachvollziehbar.
  - Keine Konfiguration in einer Datenbank, das vereinfacht Restore und Umzug.
  - Bei acht bis zehn Diensten ist der Mehraufwand gering.
- **NPM wäre die Alternative**, wenn du lieber mit einer Web-Oberfläche arbeitest und keine Labels pflegen willst.

## Warum DNS-01

- HTTP-01 braucht Port 80 aus dem Internet. Das soll nicht sein.
- DNS-01 beweist den Domain-Besitz über einen DNS-Eintrag. Die Dienste bleiben intern, die Zertifikate werden trotzdem gültig.
- Wildcard-Zertifikate (`*.deine-domain.de`) sind nur über DNS-01 möglich.

## Voraussetzungen

- Eigene Domain, bei einem Anbieter, der von Traefik (lego) unterstützt wird
- API-Token des DNS-Anbieters mit Schreibrecht nur auf die Zone
- Port 443 im Heimnetz erreichbar, Ports 80/443 nicht ins Internet weitergeleitet
- AdGuard als lokaler DNS-Server, der die Subdomains auf den Pi auflöst

## Zielbild

- Traefik-Container mit Entrypoints `web` (Port 80, nur Redirect auf HTTPS) und `websecure` (Port 443)
- Zertifikat-Resolver `letsencrypt` mit DNS-01 über den Provider der Domain
- Docker-Provider, Labels pro Dienst, `exposedByDefault=false`
- Docker-Zugriff über `tecnativa/docker-socket-proxy` statt direkt über den Socket
- Speicher für Zertifikate: `acme.json` mit chmod 600, im restic-Backup enthalten
- Dashboard nur intern erreichbar, ohne öffentlichen Zugang
- Lokale DNS-Auflösung in AdGuard: Rewrite `*.deine-domain.de` → IP des Pi

## Dienste, die umgestellt werden

| Dienst | Aktuell | Ziel-URL | Hinweis |
|---|---|---|---|
| Mealie | `http://<pi>:9000` | `https://mealie.<domain>` | zuerst umstellen, geringes Risiko |
| Uptime Kuma | `http://<pi>:3001` | `https://status.<domain>` | danach Monitore anpassen |
| Paperless | `http://<pi>:8000` | `https://paperless.<domain>` | Port vorher bestätigen |
| Immich | (geplant, 2283) | `https://immich.<domain>` | bei Einrichtung direkt über Traefik |
| Portainer | `https://<pi>:9443` | `https://portainer.<domain>` | Zugriff zusätzlich einschränken |
| AdGuard-UI | Port unklar | `https://adguard.<domain>` | Port vorher bestätigen |
| netdata, glances | 19999, 61208 | optional | nur intern |

Hinweis: Mealie und Uptime Kuma sind in dieser Notiz mit ihren Standardports eingetragen. Der tatsächliche Stand ist vor dem Umstellen zu prüfen.

## Phasen

### Phase 0 – Vorbereitung
- [ ] Domain festlegen, DNS-Anbieter ermitteln
- [ ] Prüfen, ob der DNS-Anbieter in der Traefik-Dokumentation für DNS-01 steht
- [ ] API-Token mit minimalem Recht anlegen (nur die Zone), in einer Datei mit chmod 600 ablegen, nicht im Compose-Eintrag
- [ ] Ports der offenen Dienste prüfen (AdGuard-UI, Dienste hinter 80/443)

### Phase 1 – Traefik installieren
- [ ] Compose-Eintrag mit festem Versions-Tag (keine `latest`-Tags)
- [ ] Socket-Proxy mit Leserechten einrichten
- [ ] `acme.json` anlegen, chmod 600
- [ ] Traefik starten, Logs auf Fehler prüfen
- [ ] Testdienst (z. B. `whoami`) mit Label anbinden und Zertifikat prüfen

### Phase 2 – AdGuard
- [ ] DNS-Rewrite `*.<domain>` auf die IP des Pi anlegen
- [ ] Auflösung von außen und innen testen (Heimnetz und WireGuard)

### Phase 3 – Dienste umstellen
- [ ] Mealie zuerst, dann Uptime Kuma
- [ ] Danach Paperless, Portainer und AdGuard-UI
- [ ] Immich direkt mit HTTPS aufsetzen
- [ ] Alte HTTP-Ports nach Umstellung schließen, die Dienste nur noch über Traefik erreichbar machen

### Phase 4 – Monitoring und Backup
- [ ] Uptime-Kuma-Monitore auf HTTPS-Adressen umstellen
- [ ] Zertifikatsablauf in Uptime Kuma überwachen (Option für Zertifikat-Check)
- [ ] `acme.json` ins restic-Backup aufnehmen

### Phase 5 – Pflege
- [ ] Traefik-Version manuell aktualisieren, Release-Notes lesen
- [ ] Zertifikatserneuerung einmal im Quartal prüfen

## Sicherheit

- Dashboard nicht öffentlich, am besten nur über WireGuard erreichbar
- Socket-Proxy statt direktem Docker-Socket
- Standardmäßig keine Dienste exponieren (`exposedByDefault=false`)
- Admin-Oberflächen (Portainer, AdGuard) mit eigener Authentifizierung und, wenn möglich, Zugriffsbeschränkung
- API-Token nie in Logs oder Notizen im Klartext

## Optionen für HTTPS im Heimnetz (Stand 2026-11-29)

| Option | Gültige Zertifikate | Aufwand | Passt für |
|---|---|---|---|
| **A: Eigene Domain + Traefik/DNS-01** (Entscheidung oben) | ja, öffentlich vertraut | Domain kaufen (ca. 10 €/Jahr), DNS-API-Token | Alle Geräte inkl. iPhone ohne Zusatzschritt |
| **B: Interne CA (step-ca oder mkcert) + Traefik** | nein, nur für eigene Geräte | Root-Zertifikat auf jedem Gerät installieren | Rein lokal, ohne Domain |
| **C: Tailscale mit Magic-DNS und HTTPS** | ja (Tailscale-Zertifikate) | Tailscale-Konto, Gerät im Tailnet | Zugriff von unterwegs, ohne Ports |

Empfehlung: **Option A**, sobald eine Domain feststeht. Der Grund ist die App auf dem iPhone. Bei Option B muss das Root-Zertifikat auf dem iPhone als Profil installiert und unter „Zertifikatsvertrauen“ aktiviert werden. Das ist machbar, aber bei jedem neuen Gerät und jedem Ablauf wieder Arbeit.

Hinweis: Mit einer reinen LAN-Adresse (`192.168.x.x`) bekommst du **kein** Let's-Encrypt-Zertifikat. Dafür braucht es einen Domainnamen.

## Aktualisierte Entscheidung: rein lokal (Option B)

Vorgabe: Betrieb nur im Heimnetz, keine öffentliche Domain, kein Let's Encrypt. Gewählt: **eigene Root-CA auf dem Mac, Wildcard-Zertifikat für den Pi, Traefik mit File-Provider.**

### Namensraum
- Domain `home.arpa` (RFC 8375, für Heimnetze reserviert, kollidiert nicht mit öffentlichen Domains)
- Dienste: `paperless.home.arpa`, `status.home.arpa`, `mealie.home.arpa` usw.
- Wildcard-Zertifikat `*.home.arpa`

### Zertifikate
- **Root-CA:** Schlüssel bleibt auf dem Mac (nicht auf dem Pi), Laufzeit 10 Jahre
- **Leaf-Zertifikat:** Wildcard `*.home.arpa` plus `home.arpa`, Laufzeit **höchstens 398 Tage**. Apple akzeptiert für Server-Zertifikate keine längere Laufzeit. Der Ablauf ist also jährlich.
- Auf den Pi kommen nur Leaf-Zertifikat und Leaf-Schlüssel (`chmod 600`), nie der Root-Schlüssel
- Werkzeug: `openssl` oder `step` CLI. Die Befehle werden in Phase 1 festgehalten.

### Verteilung
- Root-Zertifikat auf iPhone, Mac und alle weiteren Geräte installieren
- iPhone: Profil installieren, dann unter Einstellungen → Allgemein → Info → Zertifikatsvertrauen die CA aktivieren. Ohne diesen letzten Schritt bleibt die Verbindung unsicher.

### Namensauflösung
- AdGuard: DNS-Rewrite `*.home.arpa` → IP des Pi
- Die Geräte müssen AdGuard als DNS nutzen (Router-DHCP oder manuell)

### Traefik
- Keine ACME-Resolver nötig. Statt dessen Datei-Provider mit Zertifikat und Schlüssel
- Entrypoints `web` (Redirect auf HTTPS) und `websecure` bleiben wie oben beschrieben
- Socket-Proxy, `exposedByDefault=false` und Labels bleiben gleich

### Phasen (Option B)
- [ ] Root-CA auf dem Mac erzeugen, Schlüssel sichern (Passwortmanager oder verschlüsseltes Backup)
- [ ] Wildcard-Leaf-Zertifikat für `*.home.arpa` erzeugen, Laufzeit 398 Tage, Ablaufdatum notieren
- [ ] Zertifikat und Schlüssel auf den Pi kopieren, `chmod 600`
- [ ] Traefik mit File-Provider starten, Testdienst `whoami` über `https://whoami.home.arpa` prüfen
- [ ] AdGuard-Rewrite anlegen, Auflösung prüfen
- [ ] Root-CA auf Mac und iPhone installieren, Vertrauen aktivieren, Testaufruf im Browser
- [ ] Paperless Mobile über `https://paperless.home.arpa` testen. Das löst auch das HTTP-Problem der App.
- [ ] Ablaufdatum des Leaf-Zertifikats in den Kalender bzw. Uptime Kuma eintragen (Zertifikat-Check)
- [ ] Root-CA-Schlüssel und Leaf-Zertifikate ins Backup (Root-Schlüssel verschlüsselt, nur auf Mac)

### Architektur

```mermaid
flowchart LR
    subgraph Mac["Mac (offline-Werkzeug)"]
        CA["Root-CA<br/>Schlüssel bleibt hier"]
    end

    subgraph Clients["Geräte im Heimnetz"]
        iPhone["iPhone<br/>Paperless Mobile<br/>Root-CA vertraut"]
        Browser["Browser Mac"]
    end

    subgraph Pi["Raspberry Pi (Docker)"]
        AdG["AdGuard Home<br/>DNS: *.home.arpa → Pi"]
        Traefik["Traefik<br/>TLS mit Wildcard-Zertifikat<br/>Port 80 → Redirect, 443 HTTPS"]
        Sock["Socket-Proxy"]
        Paperless["Paperless-ngx<br/>+ DB + Redis"]
        Other["Weitere Dienste<br/>Mealie, Uptime Kuma, Portainer"]
    end

    Gmail["Gmail<br/>IMAP, Label Paperless"]
    Cloud["grive-crypt<br/>Restic-Backup, verschlüsselt"]

    CA -. "signiert Wildcard-Zertifikat<br/>(einmal, jährlich)" .-> Traefik
    CA -. "Root-Zertifikat installieren" .-> iPhone
    CA -. "Root-Zertifikat installieren" .-> Browser

    iPhone -- "1. DNS-Anfrage" --> AdG
    iPhone -- "2. HTTPS 443" --> Traefik
    Browser -- "HTTPS 443" --> Traefik

    Traefik -- "Labels via Socket-Proxy" --> Sock
    Traefik --> Paperless
    Traefik --> Other

    Paperless -- "IMAP 993, ausgehend" --> Gmail
    Pi -- "nächtliches Backup" --> Cloud
```

### Nachteile, die du kennen solltest
- Jede Erneuerung des Leaf-Zertifikats ist manuell. Ohne Automatisierung gerät man jährlich in Zugzwang, deshalb die Erinnerung.
- Außerhalb des Heimnetzes funktioniert das nur über WireGuard, und auch dort nur, wenn das Root-Zertifikat auf dem Gerät installiert ist.
- Option C (Tailscale) bleibt als Ergänzung möglich, wenn du von unterwegs zugreifen willst.

## Offene Entscheidungen

- Lokal bestätigt: Option B ist gewählt.
- Soll die Erneuerung später mit `step-ca` (ACME gegen die eigene CA) automatisiert werden? Das ist mehr Aufwand, spart aber das jährliche Handwerk.
- Traefik oder NPM? Entschieden: Traefik, falls du das anders willst, passe die Notiz an.
- Sollen Dienste auch von außerhalb des Heimnetzes über HTTPS erreichbar sein, oder nur über WireGuard?

## Verweise

- [[Pi Setup-Übersicht]]
- [[Pi Uptime Kuma]]
- [[Pi Mealie]]
- [[Pi Backup-Migration Restic]]
