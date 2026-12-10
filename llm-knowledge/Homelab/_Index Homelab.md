---
type: moc
tags: [homelab, uebersicht]
status: lebend
updated: 2026-12-10
---

# Homelab — Übersicht

## Einstieg
- [[Pi Setup-Übersicht]] — ⭐ Gesamtzustand des Pi (Snapshot 2026-11-27), zuerst lesen

## Pi/ — Dienste und Betrieb
- [[Pi Firewall-Strategie]] — Ist-Stand, Befund, Zielbild
- [[Pi Reverse Proxy]] — HTTPS-Zugriff auf die Dienste
- [[Pi Uptime Kuma]] — Monitoring und Benachrichtigung
- [[Pi Backup-Migration Restic]] — rclone-Export → Restic
- [[Pi Mealie]] — Rezeptverwaltung
- [[Pi Paperless Gmail-Import]] — Dokumentenimport aus Gmail
- [[Pi Readest]] — E-Book-Reader

## Plattform/ — Hardware und Virtualisierung
- [[Proxmox VE – Grundlagen und Zielbild]] — HAOS + Docker auf Proxmox
- [[Mini-PC Intel N150 – Alternativen]] — Hardware-Optionen

## Prinzip für neue Notizen
1. Frontmatter mit `type`, `tags`, `status`, `updated`.
2. Dienste auf dem Pi gehören nach `Pi/`, alles zu Virtualisierung und Hardware nach `Plattform/`.
3. Diese Datei ergänzen.
