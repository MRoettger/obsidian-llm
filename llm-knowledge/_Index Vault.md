---
type: moc
tags: [uebersicht, vault, index]
status: lebend
updated: 2026-12-10
---

# 🗂️ Vault — Einstiegspunkt

Zentrale Übersicht über alle Wissensbereiche. Jeder Bereich hat einen eigenen Index; diese Seite ist nur die Landkarte.

| Bereich | Notizen | Einstieg |
|---|---:|---|
| **Laufen** | 22 | [[_Index Laufen]] — Training, Rennen, Kalender, Status |
| **Radsport** | 6 | [[_Index Radsport]] — Vuelta 2026, Ausrüstung |
| **Bücher** | 15 | [[Bücherübersicht]] — Leseliste, gelesen, pro Jahr |
| **Gesundheit** | 9 | [[_Index Gesundheit]] → Longevity-Literatur |
| **Homelab** | 11 | [[_Index Homelab]] — Raspberry Pi, Proxmox, Dienste |
| **Python** | 9 | [[_Index Python]] — Sprachgrundlagen, Erkenntnisse |
| **Urlaub** | 4 | [[_Index Urlaub]] — Reisen 2026 |
| **Radurlaub** | 1 | [[Übersicht Radurlaub]] — Planung 6 Personen |
| **Politik** | 1 | [[Generationenkonflikt-Analyse]] |
| **Programming** | 1 | [[Lean]] |
| **Smart Home** | 1 | [[Temperaturen Homematic]] |
| **Meta** | 1 | [[Obsidian-Struktur-Analyse 25.06.2026]] — Vault-Konventionen (Historie) |

## Konventionen

1. **Flache Ordner pro Bereich.** Keine thematischen Unterordner — Filterung läuft über `type` und `tags` im Frontmatter. Ausnahmen mit Begründung: `Books/Buchliste/` (Pfad wird vom Bücher-Skill und von Dataview-Abfragen verwendet) und `Gesundheit/Longevity/` (Literatur-Sammlung mit eigenem Index).
2. **Ein Index pro Bereich**, benannt `_Index <Bereich>.md`. Eindeutiger Dateiname, damit Wikilinks nicht zwischen Bereichen springen. Neue Notizen werden dort verlinkt. Bereiche mit nur einer Notiz (Radurlaub, Politik, Programming, Smart Home) bekommen keinen eigenen Index — dort führt der Link oben direkt zur Notiz.
3. **Frontmatter ist Pflicht:** `type`, `tags`, `status`, `updated`.
4. **Namen:** Datum als `YYYY-MM-DD`; Zeiträume als `YYYY-MM-DD bis MM-DD`, wenn beide Daten im selben Jahr liegen (sonst zweites Jahr ausschreiben).

## Frontmatter-Vokabular

`type`: `moc` · `uebersicht` · `wissen` · `literatur` · `quelle` · `projekt` · `strategie` · `referenz` · `status` · `ziele` · `plan` · `checkliste` · `praeferenzen` · `erkenntnisse` · `trainingslog` · `wettkampf` · `wochenbericht` · `urlaub` · `einkaufsliste` · `messwerte` · `analyse` · `meta` · `book`

`status`: `lebend` · `stabil` · `laufend` · `planung` · `geplant` · `aktiv` · `abgeschlossen` · `ueberholt` · `archiv`

Datumsfelder: `updated` (letzte inhaltliche Änderung) und `created` (Anlage). Keine Varianten wie `erstellt`, `stand`, `date`.
