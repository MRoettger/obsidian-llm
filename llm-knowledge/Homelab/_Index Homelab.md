---
type: moc
tags: [homelab, uebersicht]
status: lebend
updated: 2026-12-10
---

# Homelab — Übersicht

Raspberry Pi als Dienst-Host, Proxmox als Virtualisierungsplattform. Alle Notizen sind Projektdokumentationen mit Ist-Stand und Entscheidungen.

## Einstieg
- [[Pi Setup-Übersicht]] — ⭐ Gesamtzustand des Pi (Snapshot 2026-11-27), zuerst lesen

## Sicherheit & Betrieb
- [[Pi Firewall-Strategie]] — Ist-Stand, Befund, Zielbild
- [[Pi Reverse Proxy]] — HTTPS-Zugriff auf die Dienste
- [[Pi Backup-Migration Restic]] — rclone-Export → Restic
- [[Pi Uptime Kuma]] — Monitoring und Benachrichtigung

## Dienste auf dem Pi
- [[Pi Mealie]] — Rezeptverwaltung
- [[Pi Paperless Gmail-Import]] — Dokumentenimport aus Gmail
- [[Pi Readest]] — E-Book-Reader

## Plattform & Hardware
- [[Proxmox VE – Grundlagen und Zielbild]] — HAOS + Docker auf Proxmox
- [[Mini-PC Intel N150 – Alternativen]] — Hardware-Optionen

## Prinzip für neue Notizen
1. Frontmatter mit `type`, `tags`, `status`, `updated`.
2. Diese Datei um einen Link ergänzen, einsortiert nach Thema.
3. Keine neuen Unterordner — Filterung über `type` und `tags`.
