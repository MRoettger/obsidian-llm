---
type: projekt
tags: [homelab, raspberry-pi, paperless, gmail, automation]
status: geplant
updated: 2026-11-29
---

# Pi Paperless Gmail-Import

Ziel: Verschiebe ich eine E-Mail in Gmail in den Ordner/Label `Paperless`, landet ihr Anhang automatisch in Paperless. Die E-Mail wird danach aus dem Label `Paperless` entfernt, damit sie nicht erneut verarbeitet wird.

## Ausgangslage (geprüft 2026-11-29)

- Paperless-ngx **3.5.1** (`ghcr.io/paperless-ngx/paperless-ngx:latest`) läuft seit ca. 2 Tagen healthy unter `~/apps/paperless`, Web-UI auf Port 8000 (`0.0.0.0:8000`, also im LAN erreichbar).
- Stack: `webserver`, `db` (postgres:18, nicht nach außen exponiert), `broker` (valkey). Compose-Datei `docker-compose.yaml`, Umgebung in `docker-compose.env`.
- Mail-Konten: 0 angelegt. Die Mail-Funktion ist im Stack also verfügbar, aber nicht genutzt.
- Dokumente: 105. Speicher `/`: 185 GB frei.
- Der eingebaute Mail-Consumer reicht. Ein eigenes Skript ist nicht nötig.

## Befund: was sinnvoll ist

- **Authentifizierung: App-Passwort, nicht Gmail-OAuth.** Paperless 3.5 kann Gmail per OAuth2. Dafür braucht es aber eine Google-Cloud-Anmeldung mit einer Callback-URL, die Google akzeptiert. Die Paperless-Instanz hat nur eine LAN-Adresse (kein HTTPS, kein öffentlicher Name). Das ist mit einem App-Passwort einfacher und zuverlässig.
- **Aktion nach Verarbeitung: „Verschieben“ nach `Paperless/Erledigt`.** Die Dokumentation sagt, dass Paperless nur Mails verarbeitet, aus denen tatsächlich Dokumente entstanden sind, und dass die Aktion eine erneute Verarbeitung verhindert. Bei Gmail entspricht „Verschieben“ dem Entfernen des Labels `Paperless`. Das passt zum Ordner-Gedanken.
- **Konsumfall: „Nur Anhänge“** (`ATTACHMENTS_ONLY`). Eine Option „Eml“ oder „Alles“ würde zusätzlich die komplette Mail als Dokument ablegen. Das wolltest du nicht.
- **Ordnernamen:** Bei Unterordnern ist das Trennzeichen je nach Server unterschiedlich (`/`, `.` oder `|`). Gmail nutzt `/`. Beim ersten Versuch prüfen, ob `Paperless/Erledigt` gefunden wird. Falls nicht, steht die Ordnerliste im Paperless-Log.
- **Abfrageintervall:** Die „ca. 10 Minuten“ aus dem ersten Plan sind nicht belegt. Vor der Umsetzung prüfen (Konfiguration der Mail-Aufgabe in der Paperless-Doku für 3.5).
- **Backup-Anbindung:** Mail-Zugangsdaten liegen in der Paperless-DB. Der Restic-Plan sichert den Postgres-Dump, also sind sie dort enthalten und sollten entsprechend verschlüsselt bleiben (Restic verschlüsselt standardmäßig).
- **Kleiner Nebenbefund:** Die Compose-Datei enthält das DB-Passwort `paperless` im Klartext. Der Port 5432 ist nicht veröffentlicht, daher ist das Risiko gering. Trotzdem wäre ein eigenes Passwort in `.env` sauberer.
- **Port 8000 offen im LAN:** Das steht schon in der Firewall-Notiz. Für den Mail-Import ändert sich daran nichts.

## Zielbild

```
Gmail: Mail → Label "Paperless"
   │  (IMAP-Abfrage durch Paperless, ca. alle 10 Min)
   ▼
Paperless Mail-Regel: nur Anhänge, Ordner "Paperless"
   │  Dokument wird konsumiert, Tags/Korrespondent gesetzt
   ▼
Gmail: Mail wird nach "Paperless/Erledigt" verschoben
          (Label "Paperless" fällt weg → keine Doppelverarbeitung)
```

## Entscheidungen vorab

- **Authentifizierung:** App-Passwort (Google-Konto mit 2-Faktor-Authentifizierung nötig) oder OAuth2 über Paperless. App-Passwort ist der einfachere Weg. OAuth2 ist sauberer, wenn ein Google-Cloud-Projekt eingerichtet werden soll.
- **Nach der Verarbeitung:** Verschieben nach `Paperless/Erledigt` (empfohlen) oder nur als gelesen markieren.
- **Scope:** Nur Anhänge (PDF/Bild) konsumieren. Der E-Mail-Text wird nicht als PDF abgelegt, außer ausdrücklich gewünscht.
- **Filter:** Zunächst keine Absender-/Betreff-Filter, da der Ordner selbst als Filter dient.

## Phasen

### Phase 0 – Vorbereitung Gmail
- [ ] Gmail-IMAP aktivieren (Einstellungen → Weiterleitung und POP/IMAP → IMAP aktivieren)
- [ ] Label `Paperless` anlegen und `Paperless/Erledigt` als Unterlabel
- [ ] 2-Faktor-Authentifizierung am Google-Konto prüfen
- [ ] App-Passwort erzeugen und im Passwortmanager ablegen
- [ ] Prüfen, dass beide Labels in IMAP als Ordner sichtbar sind (Gmail zeigt Labels als IMAP-Ordner)

### Phase 1 – Paperless: Mail-Konto
- [x] Paperless-Version geprüft: 3.5.1
- [ ] In der Web-UI unter Einstellungen → Mail ein Konto anlegen (Typ: IMAP, nicht OAuth):
  - IMAP-Server `imap.gmail.com`, Port 993, SSL
  - Benutzer: Gmail-Adresse, Passwort: App-Passwort
  - Verbindung testen
- [ ] Keine Zugangsdaten in `docker-compose.yml` oder Dateien schreiben, nur in der Paperless-DB

### Phase 2 – Paperless: Mail-Regel
- [ ] Neue Regel anlegen:
  - Ordner: `Paperless`
  - Anhänge: nur PDF und Bilder
  - Aktion nach Verarbeitung: Verschieben nach `Paperless/Erledigt`
  - Titel aus Betreff oder Dateiname übernehmen
  - Optional Tag `Mail-Import` setzen, damit Herkunft im Dokument sichtbar ist
- [ ] Abfrageintervall prüfen (Standard ca. 10 Min, bei Bedarf anpassen)

### Phase 3 – Test
- [ ] Testmail mit PDF-Anhang an sich selbst senden
- [ ] Mail in Gmail auf Label `Paperless` setzen
- [ ] Nach einem Abfragezyklus prüfen: Dokument in Paperless vorhanden, Mail im Label `Paperless/Erledigt`, Mail nicht mehr in `Paperless`
- [ ] Mail ohne Anhang testen: Verhalten festhalten (Verarbeitung ohne Ergebnis oder Fehler)
- [ ] Mail mit mehreren Anhängen testen

### Phase 4 – Laufender Betrieb
- [ ] Fehler in Paperless-Logs prüfen (`docker compose logs -f webserver`), besonders Anmeldefehler nach Passwortänderung
- [ ] Optional Uptime Kuma: Push- oder HTTP-Check für Paperless ist schon vorgesehen, Mail-Import ist davon nicht abgedeckt
- [ ] Datenschutz: Mail-Zugangsdaten liegen in der Paperless-DB und werden mit dem Restic-Backup gesichert. Das ist im Backup-Plan zu berücksichtigen.

## Offene Fragen
- Soll nur ein Gmail-Konto angebunden werden oder mehrere?
- Sollen Dokumente automatisch Korrespondent/Typ bekommen (z. B. über Regel-Filter nach Absender)?
- Sollen Mails mit Anhang zusätzlich ohne Anhang als PDF abgelegt werden?

## Quellen zu prüfen
- Paperless-ngx Dokumentation „Mail“ (Mail-Konten und Mail-Regeln) für die aktuelle Version auf dem Pi
- Gmail-IMAP-Doku zu Labels als Ordnern und App-Passwörtern
