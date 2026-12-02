---
type: projekt
tags: [homelab, raspberry-pi, traefik, https, tls, pki, reverse-proxy]
status: geplant
updated: 2026-11-30
---

# Reverse Proxy mit HTTPS auf dem Pi

Ziel: Jeder Dienst im Heimnetz ist unter `https://<name>.home.arpa` erreichbar, mit einem Zertifikat, dem die eigenen Geräte vertrauen. Erreichbar ist das ausschließlich im Heimnetz und über WireGuard, nie aus dem Internet. Kein Let's Encrypt, keine öffentliche Domain, kein ACME, kein externer Dienst.

Stand: 2026-11-30.

## Anforderungen

| Anforderung | Umsetzung |
|---|---|
| Kein Zugriff aus dem Internet | keine Portfreigabe, IPv4- und IPv6-Firewall, Bindung an die LAN-IP |
| HTTPS ohne Zertifikatswarnung | eigene Root-CA, Wildcard-Zertifikat `*.home.arpa` |
| Namen statt IP-Adressen | AdGuard-Rewrite `*.home.arpa` → Pi |
| Ein Zertifikat für alle Dienste | Traefik als zentraler TLS-Endpunkt |
| Keine Abhängigkeit nach außen | CA und Schlüssel bleiben im Haus |

Bewusst nicht Teil des Plans: Zugriff von unterwegs ohne WireGuard, öffentlich vertraute Zertifikate, mehrere Domains, Mailserver.

## Entscheidung

**Eigene Root-CA auf dem Mac, Wildcard-Leaf für `*.home.arpa`, Traefik mit Datei-Provider, AdGuard als lokaler DNS.**

Begründung:

- Öffentliche CAs (Let's Encrypt) verlangen die Kontrolle über eine öffentliche Domain und einen Nachweis nach außen, per DNS-01 oder HTTP-01. Beides widerspricht „rein lokal“.
- `home.arpa` ist nach RFC 8375 für Heimnetze reserviert und wird nicht delegiert. Der Name kann also nicht bei einem öffentlichen Resolver landen, auch nicht versehentlich.
- Ein Wildcard-Zertifikat deckt alle Dienste und alle künftigen Namen ab. Ein neuer Dienst braucht kein neues Zertifikat, nur ein Label und einen DNS-Eintrag.
- Traefik statt Nginx Proxy Manager: Routen stehen als Labels in der Compose-Datei des Dienstes, sind versioniert und beim Dienst dokumentiert. Keine Konfiguration in einer Datenbank, das vereinfacht Restore und Umzug. Bei acht bis zehn Diensten ist der Mehraufwand gering. NPM wäre die Wahl, wenn eine Web-Oberfläche wichtiger ist als Nachvollziehbarkeit.

Preis: Das Root-Zertifikat muss auf jedes Gerät, und das Leaf-Zertifikat wird jährlich von Hand erneuert. Beides ist unten beschrieben.

```mermaid
flowchart LR
    subgraph Mac["Mac (Werkzeug, offline)"]
        CA["Root-CA<br/>Schlüssel bleibt hier"]
    end

    subgraph Heimnetz["Heimnetz, kein Zugang von außen"]
        Client["iPhone, Mac, iPad<br/>Root-CA vertraut"]
        AdG["AdGuard<br/>*.home.arpa → Pi"]
        T["Traefik<br/>443, Wildcard-Zertifikat"]
        S["Dienste<br/>Paperless, Mealie, ..."]
    end

    CA -. "signiert Leaf, jährlich" .-> T
    CA -. "Root-Zertifikat installieren" .-> Client
    Client -- "1. DNS" --> AdG
    Client -- "2. HTTPS 443" --> T
    T --> S
```

## Namensraum

Domain: **`home.arpa`**, dazu ein Name pro Dienst.

| Name | Dienst | Container-Port |
|---|---|---|
| `traefik.home.arpa` | Dashboard (nur intern) | 8080 |
| `whoami.home.arpa` | Testdienst | 80 |
| `mealie.home.arpa` | Mealie | 9000 |
| `status.home.arpa` | Uptime Kuma | 3001 |
| `paperless.home.arpa` | Paperless-ngx | 8000 |
| `immich.home.arpa` | Immich (geplant) | 2283 |
| `portainer.home.arpa` | Portainer | 9000 (HTTP, nicht 9443) |
| `adguard.home.arpa` | AdGuard-UI | 80 im Container, zu bestätigen |

Die Ports sind vor dem Umstellen zu bestätigen, siehe Phase 0.

Regeln:

- Das Wildcard-Zertifikat deckt genau eine Ebene: `mealie.home.arpa` passt, `a.b.home.arpa` nicht. Mit `openssl x509 -checkhost` geprüft.
- Nur Kleinbuchstaben, Ziffern und Bindestriche.
- Namen stabil halten: Sie landen in Lesezeichen, Apps und Monitoren.
- `home.arpa` selbst ist nicht von `*.home.arpa` abgedeckt. Wenn du die Domain direkt aufrufen willst, braucht sie einen eigenen DNS-Eintrag. Im Zertifikat ist sie enthalten.

## Zertifikate

| Element | Ort | Laufzeit | Schlüssel |
|---|---|---|---|
| Root-CA `Home CA` | Mac, `~/pki/home-arpa` | 10 Jahre | mit Passphrase, nur Mac und Backup |
| Leaf `home.arpa` + `*.home.arpa` | Pi, `/opt/traefik/certs` | 397 Tage | ohne Passphrase, `chmod 600` |

Prüfpunkte, die Apple-Geräte erzwingen:

- DNS-Namen im `subjectAltName`, nicht im CN. Der CN wird ignoriert.
- `extendedKeyUsage = serverAuth`.
- SHA-256, RSA mit mindestens 2048 Bit (oder ECDSA P-256).
- Laufzeit höchstens 825 Tage. Das ist die harte Grenze für TLS-Server-Zertifikate unter iOS und macOS. Die oft genannte 398-Tage-Regel gilt nur für Zertifikate von CAs im System-Truststore, nicht für selbst installierte Root-CAs. 397 Tage sind trotzdem sinnvoll: von Apple empfohlener Wert, mit Luft für Zeitzonen.

Erzeugung auf dem Mac (OpenSSL 3, z. B. `brew install openssl@3`; das alte LibreSSL von macOS kann `-addext` nicht zuverlässig). Ab OpenSSL 3.5 heißt die Verschlüsselung des CA-Schlüssels `-cipher aes-256-cbc`, das frühere `-aes256` entfällt:

```sh
mkdir -p ~/pki/home-arpa && cd ~/pki/home-arpa

# 1. Root-CA, Schlüssel mit Passphrase (Passphrase in den Passwortmanager)
openssl req -x509 -newkey rsa:4096 -sha256 -days 3650 -cipher aes-256-cbc \
  -keyout root-ca.key -out root-ca.crt \
  -subj "/CN=Home CA/O=Homelab" \
  -addext "basicConstraints=critical,CA:TRUE,pathlen:0" \
  -addext "keyUsage=critical,keyCertSign,cRLSign"
chmod 600 root-ca.key

# 2. Leaf-Schlüssel und CSR
openssl req -new -newkey rsa:2048 -nodes \
  -keyout home-arpa.key -out home-arpa.csr \
  -subj "/CN=home.arpa"

# 3. Leaf signieren
cat > leaf.ext <<'EOF'
basicConstraints=critical,CA:FALSE
keyUsage=critical,digitalSignature,keyEncipherment
extendedKeyUsage=serverAuth
subjectAltName=DNS:home.arpa,DNS:*.home.arpa
subjectKeyIdentifier=hash
authorityKeyIdentifier=keyid,issuer
EOF
openssl x509 -req -in home-arpa.csr -CA root-ca.crt -CAkey root-ca.key \
  -CAcreateserial -out home-arpa.crt -days 397 -sha256 -extfile leaf.ext

# 4. Prüfen
openssl verify -CAfile root-ca.crt home-arpa.crt
openssl x509 -in home-arpa.crt -noout -enddate -ext subjectAltName
openssl x509 -in home-arpa.crt -noout -checkhost mealie.home.arpa
```

Ergebnis, so getestet: `verify` meldet OK, `mealie.home.arpa` passt, `a.b.home.arpa` passt nicht.

Auf den Pi kopieren und absichern:

```sh
scp home-arpa.crt home-arpa.key pi:/tmp/
ssh pi 'sudo install -d -m 755 /opt/traefik/certs && \
        sudo install -m 644 -o root -g root /tmp/home-arpa.crt /opt/traefik/certs/ && \
        sudo install -m 600 -o root -g root /tmp/home-arpa.key /opt/traefik/certs/ && \
        rm -f /tmp/home-arpa.crt /tmp/home-arpa.key'
```

Wichtig:

- Der Root-Schlüssel kommt nie auf den Pi. Dort liegen nur Leaf-Zertifikat und Leaf-Schlüssel.
- Der Leaf-Schlüssel hat keine Passphrase, weil Traefik ihn beim Start lesen muss. Deshalb `chmod 600` und Eigentümer `root`.
- Backup: `root-ca.key` verschlüsselt im Passwortmanager, dazu `root-ca.crt` und die Leaf-Dateien ins restic-Backup. Ohne Root-Schlüssel ist eine Erneuerung nur mit neuer CA möglich, dann müssen alle Geräte neu vertrauen.

## Namensauflösung

AdGuard Home: **Filters → DNS rewrites** (deutsch: Filter → DNS-Umschreibungen), Eintrag `*.home.arpa` → `192.168.178.52`.

Nur IPv4 eintragen, bewusst:

- Der Rewrite liefert dann einen A-Record. Der Verkehr bleibt auf dem LAN-Interface und hängt nicht an einem wechselnden IPv6-Präfix.
- Die öffentliche IPv6 des Pi wird so nicht in Namen gegossen. Das ersetzt keine Firewall, siehe „Wirklich nur lokal“.

Damit die Namen funktionieren, müssen die Geräte AdGuard fragen:

- Die FRITZ!Box verteilt per DHCP sich selbst als DNS. Zwei Wege: AdGuard als Upstream in der FRITZ!Box eintragen, dann läuft jeder Client über AdGuard, oder AdGuard als DHCP-Server verwenden.
- Geräte mit fest eingetragenem DNS (manche TVs, Lautsprecher, IoT) umgehen AdGuard. Für die gilt: entweder fest auf AdGuard zeigen oder sie bleiben bei IP-Adressen.

Verschlüsseltes DNS im Browser ist die häufigste Falle:

| Client | Verhalten | Empfehlung |
|---|---|---|
| Safari, iOS | fragt den System-Resolver | unkritisch |
| Chrome, Edge „Sichere DNS“ mit festem Anbieter | fragt den gewählten DoH-Anbieter, `home.arpa` schlägt fehl | aus lassen oder AdGuard als DoH-Server eintragen |
| Firefox (TRR) | nutzt DoH, überspringt aber u. a. `.local` und die DHCP-Domäne | `home.arpa` in `network.trr.excluded-domains` oder TRR aus |
| Android „Privater DNS-Anbieter“ | fragt den eingetragenen Hostnamen | auf „Automatisch“ lassen |
| WireGuard-Clients | nutzen den DNS, den der Tunnel verteilt | dort AdGuard eintragen |

AdGuard Home kann selbst DoH und DoT anbieten. Wenn du Browser-DoH willst, dann gegen AdGuard, nicht gegen einen öffentlichen Anbieter.

## Traefik

`traefik.yml` (statische Konfiguration):

```yaml
entryPoints:
  web:
    address: ":80"
    http:
      redirections:
        entryPoint:
          to: websecure
          scheme: https
          permanent: true
  websecure:
    address: ":443"

providers:
  docker:
    endpoint: "tcp://socket-proxy:2375"
    exposedByDefault: false
    network: proxy
  file:
    directory: /etc/traefik/dynamic
    watch: true

api:
  dashboard: true
```

`dynamic/tls.yml` (Zertifikat als Standard für alle Router):

```yaml
tls:
  certificates:
    - certFile: /certs/home-arpa.crt
      keyFile: /certs/home-arpa.key
  stores:
    default:
      defaultCertificate:
        certFile: /certs/home-arpa.crt
        keyFile: /certs/home-arpa.key
```

`compose.yml` (Auszug):

```yaml
services:
  socket-proxy:
    image: tecnativa/docker-socket-proxy:0.3
    environment:
      CONTAINERS: 1
      NETWORKS: 1
      SERVICES: 1
      TASKS: 1
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock:ro
    networks: [proxy]
    restart: unless-stopped

  traefik:
    image: traefik:v3.x          # Platzhalter: konkreten Tag aus den Release-Notes eintragen, nie latest
    ports:
      - "192.168.178.52:80:80"    # nur LAN-IPv4, damit es keinen IPv6-Listener gibt
      - "192.168.178.52:443:443"
    volumes:
      - ./traefik.yml:/etc/traefik/traefik.yml:ro
      - ./dynamic:/etc/traefik/dynamic:ro
      - ./certs:/certs:ro
    networks: [proxy]
    restart: unless-stopped

networks:
  proxy:
    external: true
```

Route pro Dienst, als Labels, ohne `ports:`:

```yaml
  paperless:
    labels:
      - traefik.enable=true
      - traefik.docker.network=proxy
      - traefik.http.routers.paperless.rule=Host(`paperless.home.arpa`)
      - traefik.http.routers.paperless.entrypoints=websecure
      - traefik.http.routers.paperless.tls=true
      - traefik.http.services.paperless.loadbalancer.server.port=8000
    networks: [default, proxy]
```

Hinweise:

- Traefik und jeder veröffentlichte Dienst müssen im Netz `proxy` liegen. Den internen Verkehr (DB, Redis) dort nicht anhängen.
- `exposedByDefault: false` heißt: nur Container mit `traefik.enable=true` bekommen eine Route.
- Hängt ein Container an mehreren Netzen, wählt Traefik sonst leicht das falsche. Deshalb immer `traefik.docker.network=proxy` setzen.
- `tls=true` nutzt das Wildcard-Zertifikat aus dem Default-Store, solange der Hostname passt. Kein Zertifikat pro Dienst.
- Der Dienst hinter Traefik spricht weiter HTTP. HTTPS endet an Traefik. Deshalb muss `loadbalancer.server.port` den Port im Container treffen.
- Eingangskontrolle: `web` leitet nur auf `websecure` um. Es gibt keinen zweiten Weg.
- Das Dashboard (`api@internal`) bekommt eine eigene Route und bleibt im LAN, am besten nur über WireGuard.
- `whoami` ist der erste Test, bevor irgendein echter Dienst umgestellt wird.

## Wirklich nur lokal

Ein Zertifikat verschlüsselt, es verhindert keinen Zugriff. „Nur lokal“ entsteht ausschließlich durch die Firewall.

- **IPv4:** `ufw` mit Standard deny eingehend. Ausnahmen nur aus dem LAN-Subnetz für 22, 53, 80, 443.
- **IPv6:** Der Pi hat eine öffentliche IPv6-Adresse auf `eth0`, und Dienste lauschen auf `[::]`. IPv6 hat kein NAT. Also `IPV6=yes` in `/etc/default/ufw`, Ports auch für IPv6 schließen und die FRITZ!Box-Firewall prüfen statt annehmen.
- **Docker umgeht ufw:** Veröffentlichte Container-Ports landen in eigenen iptables-Regeln. Ports an die LAN-IP binden, Dienste hinter Traefik nur mit `expose:` betreiben, Filter in der Kette `DOCKER-USER`.
- **Traefik selbst:** `ports` an die LAN-IPv4 binden. Dann existiert gar kein IPv6-Listener für 80/443, auch wenn die Firewall falsch konfiguriert ist.
- **FRITZ!Box:** UPnP aus, keine Portfreigaben für den Pi, IPv6-Firewall prüfen (Heimnetz → Netzwerk → IPv6).
- **Test von außen:** Handy im Mobilfunknetz, WLAN aus, dann `nmap -6` gegen die IPv6-Adresse und Aufruf der öffentlichen IPv4/IPv6 auf Port 80 und 443. Erwartet: keine Antwort.
- **Keine Umwege:** kein Cloudflare Tunnel, kein Tailscale Funnel, kein ngrok. WireGuard endet im Heimnetz und ist in Ordnung.
- **Admin-Oberflächen:** Portainer, AdGuard-UI und Dashboard mit eigener Anmeldung und ohne Route, die von außen erreichbar wäre.

## Dienste, die umgestellt werden

| Dienst | Aktuell | Ziel-URL | Besonderheit |
|---|---|---|---|
| whoami | – | `https://whoami.home.arpa` | Testdienst, zuerst |
| Mealie | `http://<pi>:9000` | `https://mealie.home.arpa` | geringes Risiko, danach Port schließen |
| Uptime Kuma | `http://<pi>:3001` | `https://status.home.arpa` | Monitore auf HTTPS umstellen |
| Paperless | `http://<pi>:8000` | `https://paperless.home.arpa` | löst auch das HTTP-Problem der Mobile-App |
| Immich | geplant, 2283 | `https://immich.home.arpa` | direkt mit Traefik aufsetzen |
| Portainer | `https://<pi>:9443` | `https://portainer.home.arpa` | zuletzt, Zugriff zusätzlich beschränken |
| AdGuard-UI | Port unklar | `https://adguard.home.arpa` | zuletzt, Port vorher bestätigen |
| netdata, glances | 19999, 61208 | – | optional, nur LAN |

Reihenfolge bewusst: erst der Testdienst, dann Mealie, dann der Rest. Portainer und AdGuard-UI zuletzt, weil dort ein Fehler die Verwaltung kostet.

## Phasen

### Phase 0 – Vorprüfung
- [ ] Prüfen, was heute auf 80/443 lauscht: `sudo ss -tulpn | grep -E ':(80|443)\b'` (in der Setup-Übersicht als „nicht identifiziert“ geführt)
- [ ] Ports der Dienste bestätigen: Mealie 9000, Uptime Kuma 3001, Paperless 8000, Immich 2283, AdGuard-UI
- [ ] LAN-IPv4 und IPv6-Adresse des Pi notieren
- [ ] `sudo ufw status verbose` und FRITZ!Box-Freigaben prüfen
- [ ] Entscheiden, welche Geräte der CA vertrauen sollen

### Phase 1 – CA und Zertifikat
- [ ] Root-CA auf dem Mac erzeugen, Passphrase in den Passwortmanager
- [ ] Wildcard-Leaf erzeugen, Ablaufdatum notieren
- [ ] Zertifikat und Schlüssel auf den Pi kopieren, `chmod 600`, Eigentümer prüfen
- [ ] Root-CA-Schlüssel ins verschlüsselte Backup

### Phase 2 – Traefik installieren
- [ ] Compose mit festem Tag, Socket-Proxy, `exposedByDefault=false`
- [ ] `dynamic/tls.yml` mit Wildcard-Zertifikat als Default
- [ ] Netz `proxy` anlegen, Traefik starten, Logs auf Zertifikatsfehler prüfen

### Phase 3 – Namensauflösung
- [ ] AdGuard-Rewrite `*.home.arpa` → Pi anlegen
- [ ] Von einem Client prüfen: `dig +short mealie.home.arpa`
- [ ] Auch über WireGuard prüfen

### Phase 4 – Vertrauen und Testdienst
- [ ] `whoami` anbinden, `https://whoami.home.arpa` im Browser öffnen
- [ ] Root-CA auf dem Mac in den Schlüsselbund legen und als vertrauenswürdig markieren
- [ ] Root-CA auf dem iPhone als Profil installieren, dann Einstellungen → Allgemein → Info → Zertifikatsvertrauen → volle Vertrauensstellung aktivieren
- [ ] Aufruf ohne Warnung prüfen, auch in Safari

### Phase 5 – Dienste umstellen
- [ ] Mealie, dann Uptime Kuma
- [ ] Danach Paperless, Portainer und AdGuard-UI
- [ ] Immich direkt mit HTTPS aufsetzen
- [ ] Alte HTTP-Ports schließen, Dienste nur noch über Traefik erreichbar machen
- [ ] Paperless Mobile gegen `https://paperless.home.arpa` testen

### Phase 6 – Absicherung prüfen
- [ ] `ufw` mit IPv6 aktiv, Regeln nur aus dem LAN
- [ ] FRITZ!Box: keine Freigaben, UPnP aus
- [ ] Test von außen: Mobilfunk, `nmap -6`, Ports 80 und 443
- [ ] `ss -tulpn` gegen das Port-Register in [[Pi Firewall-Strategie]] abgleichen

### Phase 7 – Betrieb einrichten
- [ ] Ablaufdatum in den Kalender, Erinnerung 30 Tage vorher
- [ ] Zertifikats-Check in Uptime Kuma
- [ ] Root-CA und Leaf-Dateien im Backup

## Betrieb

- **Erneuerung:** jährlich die Schritte 2 und 3 aus dem Zertifikats-Abschnitt wiederholen, Dateien auf den Pi kopieren. Traefik lädt geänderte Dateien über den File-Provider selbst nach; im Zweifel `docker compose restart traefik`.
- **Überwachung:** Uptime Kuma kann den Zertifikatsablauf prüfen. Zusätzlich ein Kalendereintrag, weil der Monitor nur meldet, wenn er selbst läuft.
- **Updates:** Traefik mit festem Tag betreiben, Release-Notes lesen, bewusst aktualisieren.
- **Quartalsweise:** Ablaufdatum, Backup des Root-Schlüssels und die Firewall-Regeln prüfen.
- **Neues Gerät:** Root-CA installieren, Vertrauen aktivieren, Testaufruf. Ohne diesen Schritt zeigt jeder Browser eine Warnung.

## Fehlersuche

| Symptom | Wahrscheinliche Ursache | Prüfung |
|---|---|---|
| Zertifikatswarnung im Browser | Root-CA fehlt oder ist nicht als vertrauenswürdig markiert | Zertifikatskette anzeigen, Trust-Einstellung prüfen |
| `ERR_CERT_COMMON_NAME_INVALID` | SAN fehlt oder Name passt nicht | `openssl x509 -in home-arpa.crt -noout -ext subjectAltName` |
| Name löst nicht auf | Gerät fragt nicht AdGuard, oder Browser-DoH | `dig @192.168.178.52 mealie.home.arpa`, DoH-Einstellung prüfen |
| `404 page not found` von Traefik | Label fehlt, Hostname falsch, Dienst nicht im Netz `proxy` | `docker compose logs traefik`, Labels vergleichen |
| `502 Bad Gateway` | falscher Container-Port oder Dienst nicht erreichbar | `loadbalancer.server.port`, `docker compose ps` |
| Zertifikat gilt für `a.b.home.arpa` nicht | Wildcard deckt nur eine Ebene | flachere Namen verwenden |
| Dienst von außen erreichbar | IPv6 offen oder Port an `0.0.0.0` gebunden | `ss -tulpn`, `nmap -6`, `DOCKER-USER` |
| iPhone zeigt weiter Warnung | Profil installiert, aber Vertrauen nicht aktiviert | Einstellungen → Allgemein → Info → Zertifikatsvertrauen |

## Offene Punkte

- Was lauscht heute auf 80/443? Vor Phase 2 klären, sonst kollidiert Traefik beim Start.
- Welche Geräte brauchen Vertrauen: iPhone, Mac, iPad, Fernseher, Home-Assistant-Gerät?
- Dashboard: nur über WireGuard oder im LAN mit eigener Anmeldung?
- Erneuerung später mit `step-ca` automatisieren (ACME gegen die eigene CA)? Mehr Aufwand, spart das jährliche Handwerk.
- IPv6-Konzept: zusätzlich eine ULA vergeben, damit Namen unabhängig vom Provider-Präfix sind?

## Verweise

- [[Pi Setup-Übersicht]]
- [[Pi Firewall-Strategie]]
- [[Pi Uptime Kuma]]
- [[Pi Mealie]]
- [[Pi Readest]]
- [[Pi Backup-Migration Restic]]
