---
type: moc
tags: [laufen, uebersicht]
status: lebend
updated: 2026-12-10
---

# Laufen — Übersicht

Map of Content für alle Laufen-Notizen. Die Ordner bilden den Arbeitsablauf ab: **Planung → Training → Wettkämpfe → Auswertung**, dazu **Veranstaltungen** als Nachschlagewerk und **Referenz** als Nachschlagewerk für Zahlen.

## Planung/ — womit gesteuert wird
- **[[Athletenstatus]]** — ⭐ maßgebliche Quelle für aktuellen Zustand: Zonen, LTHR, Zielpaces, Umfangstoleranz, aktives Ziel. Schlägt bei Widerspruch alle anderen Notizen.
- [[Laufziele]] — Saisonziele, aktueller Hauptfokus
- [[Trainingspräferenzen]] — persönliche Vorgaben, haben Vorrang vor Faustregeln

## Training/ — wie trainiert wird
- [[Trainingsplan HM Sub-120 2026]] — aktiver 16-Wochen-Plan
- [[HM-Aufbau Forschungsgrundlagen 2026]] — wissenschaftliche Grundlage des Plans
- [[Intervalltraining Forschungsstand 2026]] — Evidenz zu Intervallformen
- [[Trainingsmethoden Halbmarathon Marathon]] — Methodik-Referenz HM/Marathon
- [[Trainingsbausteine 5km]] — abgeschlossener 5-km-Fokus
- [[Trainingslog 2026-07-02 Schwelle]] — Qualitätseinheit KW 27, Plan-Abgleich
- [[Urlaub 2026-07-13 bis 07-19]] — Urlaubswoche (Rennrad), Plan-Anpassung KW 29–31

## Wettkämpfe/ — wo gestartet wird
- [[Wettkampf 2027-03-21 Venloop]] — HM-Zielrennen Sub-1:20, Startplatz gesichert
- [[Wettkampf 2026-11-29 Advents-Aaseelauf]] — 10 km Münster, Nebenrennen ohne Fokus
- [[Wettkampf 2026-09-13 Münster 28]] — Wecker-28, kontrollierter Wettkampf + Datenpunkt
- [[Rennvorbereitung-Checkliste]] — Checkliste vor jedem Test/Rennen
- [[Renntag-Erkenntnisse]] — laufend gepflegte Fehler-Datenbank

## Veranstaltungen/ — was es in der Region gibt
- [[Laufkalender Osnabrück 50 km]] — alle Läufe 5–42 km im 50-km-Radius, Saison 2027, mit Serienzuordnung

## Auswertung/ — was passiert ist
- [[Umfangshistorie 2025-2026]] — 64 Wochen Wochenumfänge, Belastbarkeit und Konstanz
- [[Wochenbericht 2026-06-18 bis 06-25]]
- [[Wochenbericht 2026-06-29 bis 07-05]]
- [[Wochenbericht 2026-07-13 bis 07-19]]

## Referenz/
- [[Herzfrequenzzonen]] — Zonen-Referenz aus dem Stufentest

## Werkzeuge
- `scripts/laufcoach.py` — Rechenkern: Riegel/VDOT-Prognose, CTL/ATL/TSB, Decoupling und Schrittlängen-Drift, Wettkampf-Must-Haves, Pacing, Intervallplanung. Liest `Laufen/Planung/Athletenstatus.md`; enthält einen Snapshot davon — bei Änderungen dort nachziehen. Prüfen mit `python3 scripts/laufcoach.py --self-test`.

## Prinzip für neue Notizen
1. Immer Frontmatter mit `type`, `tags`, `status`, `updated` setzen.
2. Die passende Unterordner wählen: Planung, Training, Wettkämpfe, Veranstaltungen, Auswertung, Referenz.
3. Diese Index-Datei bei jeder neuen Notiz um einen Link ergänzen.
4. Wochenberichte und Wettkampfnotizen tragen das Datum im Namen (`YYYY-MM-DD`), damit sie chronologisch sortieren.

## Hinweis zur Aktualität

Notizen in diesem Ordner altern unterschiedlich schnell. [[Athletenstatus]] wird laufend gepflegt und gilt bei Widersprüchen. Planungsdokumente wie [[Trainingsplan HM Sub-120 2026]] halten den Stand ihrer Erstellung fest — sie werden nicht rückwirkend korrigiert, sondern durch den Athletenstatus überschrieben.

Der Laufcoach-Agent (`.opencode/agent/laufcoach.md`) liest den Athletenstatus zu Beginn jeder Session. Der Befehl `/wochencheck` fährt den wöchentlichen Soll-Ist-Abgleich und aktualisiert den Status bei Bedarf.
