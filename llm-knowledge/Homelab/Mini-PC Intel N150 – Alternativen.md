---
type: wissen
tags: [homelab, hardware, mini-pc, intel-n150, proxmox]
status: lebend
updated: 2026-12-09
---

# Mini-PC mit Intel N150 – was taugt er, was sind die Alternativen?

Der N150 ist kein schlechter Rechner, aber er ist ein 4-Kern-Einstiegschip mit einem Speicherkanal – wer Proxmox mit HAOS plus Docker-VM darauf betreibt, sitzt RAM-seitig exakt an der Decke. Diese Notiz ordnet ihn ein, vergleicht ihn mit vier Alternativklassen und sagt, wann sich welcher Kauf lohnt. Ergänzt [[Proxmox VE – Grundlagen und Zielbild]] und [[Pi Setup-Übersicht]].

---

## 1. Kurzfassung

Der N150 ist ein **Vier-Kern-E-Core-Chip ohne Hyperthreading** (Intel „Twin Lake", 6 W Base Power, 1× Speicherkanal, offiziell maximal 16 GB, 9 PCIe-3.0-Lanes, 24-EU-iGPU). Für Home Assistant, ein paar LXC und eine leichte Docker-VM reicht er locker – für „ein paar VMs" im Sinne von Proxmox ist er die Unterkante, weil **ein Speicherkanal und 16 GB offizielles Maximum** früher limitieren als die CPU.

Die eigentliche Antwort auf „bessere Alternative": Es kommt darauf an, ob du **Neuware mit Garantie und 2,5-GbE** willst (dann N150/N305 oder ein Ryzen-5825U-Board) oder ob **Preis pro Kern und RAM-Ausbaubarkeit** zählen – dann ist ein gebrauchter 1-Liter-Office-PC mit i5-8500T/9500T für 160–250 € die klar bessere Wahl, trotz 3–5 W mehr Leerlauf. Ein Achtkern-N355 kostet dagegen 550–660 € und ist damit 2026 der schlechteste Deal der ganzen Liste.

> **Wichtig zum Preisstand:** Seit dem DDR5/DDR4-Preisschub durch den KI-Boom sind Mini-PC-Komplettsysteme deutlich teurer als 2025. Ein N150 mit 16 GB/512 GB kostete Mitte 2025 rund 180–220 €, im Dezember 2026 sind es 330–400 €. Gebrauchte DDR4-Geräte mit RAM an Bord sind dadurch relativ attraktiver geworden (vgl. heise, 28.11.2026).

---

## 2. Annahme: wofür der Rechner gedacht ist

Alles Folgende unterstellt **diesen** Anwendungsfall – bitte gegen die eigene Planung prüfen, weil sich die Empfehlung sonst verschiebt (siehe Abschnitt 7):

- 24/7-Homelab-Server, ein einziger Node, kein Cluster
- Proxmox VE **oder** Docker auf Bare-Metal
- Home Assistant (HAOS-VM oder Container), dazu ein paar LXC/Container
- „Ein paar VMs" – also 1–3 leichte VMs, keine Windows-Desktops in Serie
- Niedriger Idle-Verbrauch, leise bis lautlos, Anschaffung möglichst günstig
- Kein NAS mit vielen Platten, kein Gaming, kein Videobearbeitungs-Desktop

Wenn das zutrifft, ist die entscheidende Frage nicht „welcher Prozessor ist schneller", sondern **„wie viel RAM bekomme ich in die Kiste, und was kostet mich das pro nutzbarem Kern"**. Das ist der rote Faden dieser Notiz.

---

## 3. Einordnung: was der N150 ist und wo er endet

### 3.1 Specs (Primärquelle Intel ARK)

| Merkmal | Wert | Anmerkung |
|---|---|---|
| Kerne / Threads | 4 / 4 | reine Gracemont-E-Kerne, **kein** Hyperthreading |
| Turbo | 3,6 GHz | Basistakt nennt Intel für die N-Serie nicht; Leak-Datenblatt 2,9 GHz, Geizhals 1,8 GHz |
| Cache | 6 MB Smart Cache (+2 MB L2) | |
| Base Power (TDP) | **6 W** | PL1; PL2 nicht spezifiziert, Systemlast real 20–25 W |
| Speicher | 1 Kanal, DDR4-3200 / DDR5-4800 / LPDDR5-4800 | **max. 16 GB laut Intel**, 1–2 SODIMM-Slots je Board |
| ECC | **nein** | |
| PCIe | **9 Lanes, Gen 3** | Lanes sind der limitsetzende Faktor für NVMe + NICs |
| iGPU | Intel Graphics, **24 EU**, 1,0 GHz | QuickSync: H.264/HEVC-Encode, AV1 nur Decode |
| Launch | Q1'25 | „Twin Lake" = Refresh von Alder Lake-N |

### 3.2 Reale Leistung

Der N150 ist praktisch ein N100 mit etwas höherem Takt: PassMark Multi-Core ~5.340 vs. ~5.300 beim N100, Single-Core ~1.890 vs. ~1.880 – **unter 2 % Unterschied**, in manchen Testreihen liegt der N100 sogar vorn. Ein konkreter Messwert für die ganze Box: GMKtec G3 Plus (N150, 16 GB) erreicht Geekbench 6 **1.294 Single / 3.169 Multi**. Zum Vergleich: ein i5-8500T liegt bei PassMark ~7.700–8.500, ein Ryzen 7 5825U bei ~17.850, ein i3-N305 bei ~9.550.

Für einen 24/7-Diensteserver heißt das: Alles, was single-threaded ist (HA, AdGuard, Reverse Proxy, kleine Web-Apps), läuft auf dem N150 genauso flott wie auf einem großen Ryzen. Der Unterschied entsteht erst, wenn **mehrere Dinge gleichzeitig** rechnen – parallel kompilieren, mehrere Transcodes, eine VM mit Windows.

### 3.3 Was ihn wirklich limitiert

1. **Ein Speicherkanal.** Single-Channel-DDR5-4800 liefert theoretisch ~38 GB/s, real ~25 GB/s. ZFS-ARC, KVM und Netzwerkstack teilen sich das. Das trifft Virtualisierung härter als die Kernzahl.
2. **16 GB offizielles Maximum, meist ein SODIMM-Slot.** Manche Boards (Beelink EQ14) haben zwei Slots, bleiben aber laut Hersteller bei 32 GB. Viele Besitzer fahren 32-GB-Riegel im Single-Slot – das ist außerhalb der Spezifikation und nicht garantiert (GMKtec nennt für den G3 Plus 32 GB, Intel 16 GB). Wer plant, muss das als Risiko buchen.
3. **Kein SMT → keine vCPU-Überbuchung.** 4 Kerne/4 Threads heißt praktisch 4 vCPUs als Obergrenze, danach fängt der Scheduler an zu thrashieren.
4. **9 PCIe-3.0-Lanes.** Genug für zwei NVMe und eine 2,5-GbE-NIC, nicht genug für 10 GbE plus vier SATA-Platten plus NVMe.
5. **Kein ECC.** Für ZFS „nice to have", im Consumer-Bereich aber ohnehin fast überall absent.
6. **Treiber-Fallstrick:** Der Proxmox-Kernel 6.8 (VE 8.3) erkennt die N150-iGPU nicht – mit Kernel 6.11 fiel in einem Messaufbau der Verbrauch von 8,5 W auf 5,9 W. Vor iGPU-Passthrough also erst Kernel aktualisieren.

### 3.4 Der Punkt, der für dein Zielbild zählt

In [[Proxmox VE – Grundlagen und Zielbild]] ist die Beispielbelegung: Host + ZFS-ARC 3–4 GB, HAOS 4 GB, Docker-VM 6–8 GB, 2–3 LXC je 0,5 GB, ~1 GB Reserve. Das sind **14–16 GB**. Auf einem N150 mit 16 GB ist damit **null Luft** – jede zusätzliche VM oder ein Immich-Container sprengt das Budget, und aufrüsten geht offiziell nicht. Genau hier – nicht bei der CPU – scheitert der N150 für dieses Zielbild.

---

## 4. Alternativen, nach Kategorien

### 4.1 Intel, größer: i3-N305 / Core 3 N355 (8 E-Kerne)

**Was besser ist:** doppelte Kernzahl (8C/8T), 32 EU iGPU, ~1,7–1,8× Multi-Core-Leistung. Single-Thread bleibt praktisch identisch – dieselben Gracemont-Kerne, nur mehr davon. Wichtig: **derselbe einzelne Speicherkanal, dieselben 16 GB offizielles Maximum, dieselben 9 Lanes.** Der Flaschenhals wandert also nicht weg, er wird nur breiter.

**Was es kostet (Abruf 09.12.2026):**
- i3-N305-Komplettsystem: ab ~409 € (16 GB), ab ~529 € (32 GB) laut Geizhals-Aggregat
- N305-Fanless-Appliance mit 4× 2,5-GbE (CWWK/Topton, i226-V): ~280–360 €, CWWK-Liste $317 / $273 im Sale (barebone)
- Core 3 N355 (Nachfolger, 3,9 GHz): ASUS NUC14 Essential 16/500 **609–659 €**, Minix NUC355 16/512 549 €, Captiva 729 €

**Nachteile:** Der Aufpreis gegenüber dem N150 ist real, der Leistungsgewinn bei den eigenen Workloads oft nicht. Der N355 ist 2026 durch die Speicherpreise völlig aus dem Preis-Leistungs-Fenster gefallen: 550–660 € für 8 E-Kerne, die single-threaded nicht schneller sind als ein 200-€-Gebrauchtrechner.

**Für wen:** Firewall/Router mit Suricata/Zenarmor und 4× 2,5-GbE (dort ist der N305 mit 9–12 W Idle und 4 NICs wirklich sinnvoll), oder wer partout 8 Kerne in einer neuen, kleinen, lüfterlosen Kiste mit Garantie will. Nicht für „ich brauche mehr RAM".

### 4.2 Aktuelle x86-Mini-PCs mit echtem Leistungssprung

**AMD Ryzen 7 5825U (Zen 3, 8C/16T)** – der interessanteste Kandidat dieser Klasse, weil er **Dual-Channel-DDR4 mit 2 SODIMM-Slots und 64 GB** bietet:
- GMKtec NucBox M5 Plus: barebone 259,99 €, 16 GB/512 GB 379,99 €, 32 GB/1 TB 409,99 € (GMKtec EU; zum Abruf ausverkauft), **2× 2,5-GbE**
- Idle: 6,4 W unter Linux, 8,2 W unter Windows (Besitzer-Messung), 7–9 W in Kuratierungs-Datenbanken
- PassMark ~17.850 – das 3,3-fache eines N150, bei ähnlichem Idle-Verbrauch

**AMD Ryzen 5 7640HS / 7 8745H (Zen 4)** – neuere Generation, mehr Single-Thread, aber teurer und nicht sparsamer:
- Minisforum UM760 Slim (7640HS, 6C/12T): 16 GB/1 TB 629–679 €, Idle **< 9 W** (heise-Messung)
- Minisforum UM870 Slim (8745H, 8C/16T): 16 GB/1 TB 759 €, barebone ab 339 €, Idle ~13 W

**AMD Ryzen 5 8645HS (Zen 4, 6C/12T)** – als Barebone interessant, weil **2× 2,5-GbE und 2 SODIMM bis 64 GB**: MSI Cubi Z AI 8M ab ~390 € barebone (zzgl. RAM/SSD, was 2026 teuer ist).

**Intel Core i5-12450H (4P+4E, 8C/12T)** – z. B. GMKtec NucBox M3, ~300 € (Barebone-nahe Konfiguration), Testgerät 32 GB/1 TB ~450 €:
- **Dual-Channel-DDR4, 2 Slots, bis 64 GB**, 48-EU-iGPU
- Idle **10,6–12,5 W** (Notebookcheck), bei NiPoGi CK10 9,1–13,7 W → die H-Serie ist die **ineffizienteste** Option pro Watt in dieser Liste
- Notebookcheck-Fazit: ähnliche Leistung wie ein Ryzen 5 5560U bei ~80 % mehr Verbrauch unter Last

**Für wen:** 4.2 ist die richtige Klasse, sobald du **mehr als 16–32 GB RAM** oder **mehrere echte VMs** brauchst. Innerhalb dieser Klasse ist der 5825U (DDR4, dual channel, 2× 2,5-GbE, ~380–410 €) das beste Gesamtpaket; die Zen-4-Geräte lohnen nur, wenn Single-Thread-Leistung oder eine stärkere iGPU (Transcoding, kleine Bildverarbeitung) gefragt ist.

### 4.3 Gebrauchte 1-Liter-Office-PCs (der Preis-Leistungs-Sieger)

**Was besser ist:** 6 echte Kerne (i5-8500T/9500T), **zwei** SODIMM-Slots (32 GB offiziell, 64 GB in der Praxis), zwei M.2-Slots plus 2,5"-Bay (EliteDesk 800 G4/G5, OptiPlex 7070), vPro/AMT bei den vPro-SKUs, gesockelte CPU (aufrüstbar), und ein Preis, den 2026 kein Neugerät schlägt.

**Was es kostet (eBay.de/Kleinanzeigen, 09.12.2026):**

| Modell | Günstigstes Angebot | Median | Typische Spanne |
|---|---|---|---|
| Lenovo ThinkCentre M920q (i5-8500T) | 163 € | 302 € | 279–386 € |
| HP EliteDesk 800 G4 Mini (i5-8500T) | 156 € | 279 € | 220–333 € |
| Dell OptiPlex 7070 Micro (i5-9500T) | 179 € | 284 € | 240–483 € |

Realistisch mit 8–16 GB und SSD: **160–250 €**. Ein Händler-Refurbished-Gerät (12 Monate Garantie) liegt bei ~200–300 €, z. B. OptiPlex 7070 Micro i5-9500T/8 GB/256 GB für 199 €.

**Idle-Verbrauch:** ServeTheHome misst **11–12 W** (EliteDesk 800 G4, i5-8500T, Windows), M920q **12–15 W**. Mit Proxmox und BIOS-Tuning berichten Besitzer **5–8 W**; das sind Community-Werte, nicht reproduziert – als Erwartung „~8–12 W" ansetzen, nicht „5 W".

**Nachteile:** kein 2,5-GbE (nur 1× GbE, zweite NIC bei HP über Flex-IO-Modul, bei Lenovo über PCIe-Riser), iGPU ohne AV1-Decode (UHD 630), nur DDR4-2666, größer/schwerer als eine Mini-Box, Netzteile sind proprietär und fehlen bei Billigangeboten gern (65-W-Brick drosselt die CPU, 90 W nötig), Lüfter unter Last hörbar. ThinkCentre/EliteDesk haben keinen offiziellen 2,5-GbE-Pfad – dafür gibt es aber den PCIe-Riser (Lenovo) für eine echte NIC.

**Für wen:** Genau dein Anwendungsfall. Wer 16–32 GB RAM, 6 Kerne, zwei SSDs und Garantie-freies Basteln für ~200 € will, ist hier richtig. Der Strommehrverbrauch gegenüber einem N150 (3–5 W ≈ 8–13 €/Jahr bei 0,30 €/kWh) amortisiert den Preisunterschied **nie** – 130 € Preisdifferenz wären 10–16 Jahre.

### 4.4 ARM und SBCs (kurz eingeordnet)

**Raspberry Pi 5 (8 GB):** 189 € nur fürs Board (Dezember 2026, stark vom RAM-Preisanstieg getroffen), betriebsbereit mit Netzteil, Kühler, M.2-HAT und SSD ~320 €. Idle ~2,8 W – unschlagbar. Aber: **kein x86, damit kein Proxmox** (Proxmox unterstützt ARM erst ab Armv9-A, Cortex-A76 fällt raus), **kein Hardware-Encoder** (Jellyfin-HW-Beschleunigung auf dem Pi ist abgekündigt), nur 1 GbE, eine PCIe-2.0-Lane. Als HA-/Docker-Host mit arm64-Images gut, als Proxmox-Ersatz ungeeignet.

**Radxa Rock 5B / ähnliche:** Idle ~1,7 W (eMMC), aber dieselben ARM-Grenzen plus schlechtere Software-Reife. Für „ein Dienst, ein Board, minimale Kosten" sinnvoll, für Virtualisierung nicht.

**Ampere/ARM-Server:** Für Homelab-Preise irrelevant, kein Angebot unterhalb von Serverhardware.

**Odroid-H4+ (N97, 4× SATA):** 237 € bei Antratek, Idle 7–8 W ohne bzw. 8,3–10,9 W mit Platten (CNX Software). Interessant **nur** als NAS-Board – die H4-Serie ist bei Hardkernel inzwischen als auslaufend markiert (Nachfolger H5). Als reiner Proxmox-Node: gleiche 16-GB-Decke wie N150, dafür SATA.

---

## 5. Vergleichstabelle

Preise: Abruf 09.12.2026, Deutschland, inkl. MwSt., Komplettsystem wenn nicht anders vermerkt. Idle-Werte sind gemessen, nicht Datenblatt – Quelle in Klammern.

| System | Kerne/Threads | Takt | TDP/PBP | RAM (Typ, max., Slots) | Idle (gemessen) | Preis ca. | Proxmox-Eignung |
|---|---|---|---|---|---|---|---|
| **Intel N150** (Beelink EQ14, GMKtec G3 Plus) | 4/4 (E) | bis 3,6 GHz | 6 W | 1–2× SODIMM, DDR4-3200/DDR5-4800, **16 GB** offiziell (32 GB lt. Hersteller) | 8,9 W (NB), 9,3 W (Geerling), 11,9 W (Tweakers); 4,6–5,9 W mit Proxmox-Tuning | **330–400 €** | ★★★☆☆ – 1–2 leichte VMs, 4 vCPU-Decke, RAM am Limit |
| **Intel i3-N305** (CWWK 4-LAN) | 8/8 (E) | bis 3,8 GHz | 15 W (9 W cTDP) | 1× SODIMM, 16 GB offiziell (32 GB üblich) | 9–12 W | 280–360 € (Appliance), ab 409 € (Mini-PC) | ★★★★☆ – mehr VMs, 4× 2,5-GbE, aber gleiche RAM-Decke |
| **Intel Core 3 N355** (ASUS NUC14) | 8/8 (E) | bis 3,9 GHz | 15 W | 1× SODIMM, 16 GB offiziell | 4,1–6,5 W (NB, NUC14) | **549–659 €** | ★★★☆☆ – technisch okay, Preis absurd |
| **AMD Ryzen 7 5825U** (GMKtec M5 Plus) | 8/16 | 2,0–4,5 GHz | 15 W (10–35 W konfig.) | **2× SODIMM, DDR4-3200, 64 GB** | 6,4 W Linux / 8,2 W Windows (Besitzer) | 260 € barebone, **380–410 €** komplett | ★★★★★ – beste Kombi aus Kernen, RAM, Idle, 2× 2,5-GbE |
| **AMD Ryzen 5 7640HS** (Minisforum UM760 Slim) | 6/12 | 4,3–5,0 GHz | 35 W | 2× SODIMM, DDR5, 96 GB | < 9 W (heise) | 629–679 € | ★★★★★ – schnell, sparsam, teuer |
| **AMD Ryzen 7 8745H** (UM870 Slim) | 8/16 | 3,8–4,9 GHz | 45 W | 2× SODIMM, DDR5, 96 GB | ~13 W (heise) | 759 € | ★★★★★ – Leistung satt, Preis hoch |
| **Intel i5-12450H** (GMKtec M3) | 8/12 (4P+4E) | 1,5/2,0–4,4 GHz | 45 W | **2× SODIMM, DDR4, 64 GB** | 10,6–12,5 W (NB) | ~300 € (Basis), ~450 € (32/1TB) | ★★★★☆ – viel Leistung, schlechte Effizienz |
| **i5-8500T** (HP EliteDesk 800 G4 Mini) | 6/6 | 2,1–3,5 GHz | 35 W | 2× SODIMM, DDR4-2666, 32 GB (64 GB praktisch) | 11–12 W (STH), 5–8 W Proxmox (Community) | **160–250 € gebraucht** | ★★★★☆ – 6 Kerne, 2 Slots, 2 SSDs, kein 2,5-GbE |
| **i5-9500T** (Dell OptiPlex 7070 Micro) | 6/6 | 2,2–3,7 GHz | 35 W | 2× SODIMM, DDR4-2666, 32 GB | 11–13 W (STH) | 179–250 € gebraucht | ★★★★☆ – wie oben, etwas mehr Takt |
| **Raspberry Pi 5, 8 GB** | 4/4 (ARM A76) | 2,4 GHz | ~5 W | verlötet, LPDDR4X, 8 GB | 2,8 W | 189 € Board, ~320 € komplett | ★☆☆☆☆ – kein Proxmox (ARM < v9), kein Encoder |

**Einordnung der Sterne:** Sie bewerten nur „Eignung als einzelner Proxmox-Node für HAOS + Docker-VM + wenige LXC", nicht absolute Leistung. Ein N150 mit 4 Sternen wäre für einen Cluster-Knoten falsch bewertet – dort zählt RAM pro Node.

---

## 6. Empfehlung

### 6.1 Beste Preis-Leistung: gebrauchter 1-Liter-PC mit i5-8500T/9500T

**HP EliteDesk 800 G4/G5 Mini, Lenovo M920q/M720q oder Dell OptiPlex 7070 Micro, 16 GB, NVMe, 160–250 €.**

Begründung: 6 echte Kerne statt 4, **zwei** RAM-Slots (32 GB spezifikationsgemäß, 64 GB in der Praxis), je nach Modell zwei M.2-Slots plus SATA-Bay (EliteDesk 800 G4/G5) bzw. ein M.2 plus 2,5"-Bay (OptiPlex 7070), gesockelte CPU, 11–12 W gemessen – und das für rund die Hälfte eines N150-Komplettsystems. Bei deiner Zielbelegung (14–16 GB) hast du damit Luft für eine weitere VM statt einer Decke. Der höhere Idle-Verbrauch kostet 8–13 €/Jahr, der Preisvorteil beträgt 100–200 € – die Rechnung geht eindeutig auf.

Worauf beim Kauf achten: **90-W-Netzteil dabei** (65 W drosselt), T-Serie (35 W) statt 65-W-CPU, zweite NIC nur via Flex-IO (HP) bzw. PCIe-Riser (Lenovo), kein AV1-Decode (relevant nur für Jellyfin mit AV1-Material).

### 6.2 Beste Neuware: N150-Box mit 2,5-GbE – oder gleich 5825U

**Wenn Garantie, Lautstärke und 2,5-GbE wichtiger sind als RAM-Reserven:** Beelink EQ14 (16 GB/500 GB, **2× 2,5-GbE**, 399 €) oder GMKtec G3 Plus (16/512, 330 €, 1× 2,5-GbE). Beide idlen bei 9–12 W, sind klein und leise, und der N150 stemmt HAOS + Docker-VM + 2 LXC – solange du bei 16 GB bleibst und keine 32-GB-Riegel außerhalb der Spezifikation riskieren willst.

**Wenn es Neuware mit Reserven sein soll:** GMKtec NucBox M5 Plus mit Ryzen 7 5825U, 32 GB/1 TB für ~410 €. Das ist der eigentliche Preis-Leistungs-Sieger unter den Neugeräten: 8C/16T, **Dual-Channel, 64 GB möglich**, 2× 2,5-GbE, 6–9 W Idle. Damit läuft dein Zielbild mit Luft statt an der Kante – für etwa den Preis eines N355.

### 6.3 „Wenn du mehr Leistung brauchst": Ryzen 7 8745H/8845HS oder 5825U

Für mehrere echte VMs, Transcoding mehrerer Streams gleichzeitig oder eine Windows-VM, die sich nicht wie ein Netbook anfühlen soll: Minisforum UM870 Slim (8745H, 16/1 TB 759 €) oder ein 8845HS-Gerät. Das ist das 3–5-fache eines N150 an Multi-Core-Leistung – bei 13 W statt 9 W Idle. Ab hier lohnt der Aufpreis nur, wenn die Workloads tatsächlich parallel sind; sonst zahlst du für Leerlaufleistung.

### 6.4 Wann der N150 trotzdem die richtige Wahl ist

- Du willst **eine** kleine, lautlose Kiste mit Garantie, 2,5-GbE und < 10 W Idle für HAOS + Docker + 2–3 LXC.
- Du akzeptierst 16 GB als feste Obergrenze (oder testest 32 GB bewusst als Bastellösung).
- QuickSync für einen Transcoding-Stream ist ein Bonus, kein Kernbedarf (N150 kann H.264/HEVC encodieren, AV1 nur dekodieren).
- Du brauchst keine zwei NICs, kein 10 GbE, keine vier SATA-Platten.
- Du willst Neuware mit Widerrufsrecht und drei Jahren Garantie statt eBay-Roulette.

**Nicht** die richtige Wahl, wenn du „ein paar VMs" wörtlich meinst (3+ mit je eigenem Windows/Linux), Immich-ML oder Paperless mit Postgres plus HAOS plus Docker gleichzeitig planst – dann ist der N150 kein Kompromiss, sondern eine Sackgasse, die du nach sechs Monaten mit einem Neukauf bezahlst.

---

## 7. Wenn der Anwendungsfall ein anderer ist

| Statt Homelab-Server willst du … | Verschiebt sich die Empfehlung so |
|---|---|
| **NAS mit 3–4 Festplatten** | N150/N305-Boxen fallen raus (keine SATA-Ports). Stattdessen Odroid-H4+ (4× SATA, 237 €, 7–11 W mit Platten) oder ein Fertig-NAS; Proxmox ist dort Nebensache. Wichtiger als CPU: SATA-Ports, Gehäuse, USV. |
| **Mediaplayer/HTPC am TV** | N150 bleibt gut (AV1-Decode, 4K60, QuickSync), aber ein N100/N150-Barebone für 150–250 € reicht; alles darüber ist Geldverbrennung. Auf HDMI 2.1 und HDR achten. |
| **Desktop-Arbeitsplatz** | N150 ist zu schwach für Browser mit vielen Tabs plus Office plus Videoschnitt. Hier Ryzen 7 8745H/8845HS oder i5-12450H – und ein Gerät mit gescheiter Kühlung, nicht die 0,6-l-Box. |
| **Router/Firewall (OPNsense)** | N305-Appliance mit 4× i226-V (280–360 €) ist die richtige Klasse; N150-Boxen mit einer NIC sind ungeeignet. |
| **Cluster aus 2–3 Nodes** | Pro Node zählt RAM, nicht Kerne: 3× gebrauchter M920q mit je 32 GB ist einem N150-Cluster klar überlegen (und günstiger als 3× N150 neu). |
| **Möglichst geringe Stromkosten** | Pi 5 (2,8 W) oder N150 mit BIOS-Tuning (5–6 W). Aber: 3 W Differenz sind ~8 €/Jahr – kein Grund, 150 € mehr auszugeben. |

---

## 8. Quellen

**Primärquellen (Hersteller/Datenblatt)**
- Intel ARK – Processor N150 (4C/4T, 6 W, 16 GB, 1 Kanal, 9 Lanes, 24 EU): https://www.intel.com/content/www/us/en/products/sku/241636/intel-processor-n150-6m-cache-up-to-3-60-ghz/specifications.html
- Intel ARK – Core i3-N305 (8C/8T, 15 W, 9 W cTDP): https://www.intel.com/content/www/us/en/products/sku/231805/intel-core-i3n305-processor-6m-cache-up-to-3-80-ghz/specifications.html
- Intel ARK – Core 3 N355 (8C/8T, 15 W): https://www.intel.com/content/www/us/en/products/sku/241639/intel-core-3-processor-n355-6m-cache-up-to-3-90-ghz/specifications.html
- Intel – N-Series Comparison Chart: https://www.intel.com/content/www/us/en/support/articles/000100305/processors.html
- GMKtec EU – NucBox M5 Plus (5825U, 2× SODIMM, 64 GB, Preise): https://de.gmktec.com/en/products/gmktec-nucbox-m5-plus-amd-ryzen-7-5825u-mini-pc
- GMKtec EU – NucBox G3 Plus (N150, 16 GB, 330 €): https://de.gmktec.com/products/gmktec-nucbox-g3-plus-intel%c2%ae-twin-lake-n150
- GMKtec EU – NucBox M3 (i5-12450H, DDR4 64 GB): https://de.gmktec.com/en/products/gmktec-nucbox-m3-intel-12th-core-i5-12450h-mini-pc
- Hardkernel – ODROID-H4 (auslaufend, Idle-Tabelle mit ASPM): https://www.hardkernel.com/shop/odroid-h4/

**Fachpresse (Messungen, Tests)**
- Notebookcheck – Intel N150 (kein HT, 24 EU, 6 W PL1, PCIe-3-Cap): https://www.notebookcheck.net/Intel-Processor-N150-Processor-Benchmarks-and-Specs.951351.0.html
- Notebookcheck – Beelink EQ14 (Idle 8,91 W, Last 21,2 W, 24 dB(A)): via Starryhope-Zusammenstellung, https://www.starryhope.com/minipcs/intel-n100-vs-n150/
- Notebookcheck – GMKtec NucBox M3 i5-12450H (Idle 10,6/11,9/12,5 W, Fazit zur Effizienz): https://www.notebookcheck.com/GMKtec-NucBox-M3-mini-PC-im-Test-Core-i5-12450H-ist-einfach-zu-leistungshungrig.766982.0.html
- Notebookcheck – NiPoGi CK10 i5-12450H (Idle 9,1–13,7 W): https://www.notebookcheck.net/NiPoGi-CK10-review-The-mini-PC-with-an-Intel-Core-i5-12450H-and-16-GB-RAM-falls-short-of-expectations.760586.0.html
- ServeTheHome – HP EliteDesk 800 G4 Mini TinyMiniMicro (11–12 W Idle): https://www.servethehome.com/hp-elitedesk-800-g4-mini-tinyminimicro-guide-review/
- ServeTheHome – Fanless i3-N305 4× 2,5-GbE Firewall (Preisniveau, Thermik): https://www.servethehome.com/almost-a-decade-in-the-making-our-fanless-intel-i3-n305-2-5gbe-firewall-review/
- heise – Minisforum UM760 Slim (Idle < 9 W; UM870 ~13 W; DDR5-Preisanstieg): https://www.heise.de/bestenlisten/testsieger/top-10-der-beste-mini-pc-mit-windows-11-ueber-80-modelle-im-test/6cybv8w
- ComputerBase – Beelink SER8 (TDP-Tabelle 8645HS/8845HS): https://www.computerbase.de/artikel/pc-systeme/beelink-ser8-amd-ryzen-7-8845hs-test.88562/
- CNX Software – Odroid-H4+ Review (Idle 7,0–10,9 W je nach Bestückung): https://www.cnx-software.com/2024/05/26/odroid-h4-plus-review-intel-n97-nas-kit-fanless-sbc-ubuntu-24-04/
- Tweakers – GMKtec G3 Plus (Idle 11,9 W, Load 24 W, Preise 2025): https://tweakers.net/reviews/13374/gmktec-nucbox-g3-plus-met-intel-n150-een-simpele-zuinige-en-goedkope-mini-pc.html
- Igor'sLAB – Beelink EQ14 (Idle 11,8 W unter Windows, 25–30 W Last): https://www.igorslab.de/en/beelink-eq14-mini-pc-im-test/6/
- raspberry.tips – N100/N150/N350 PassMark-Vergleich (Okt. 2026): https://raspberry.tips/en/raspberrypi-tutorials/mini-pc-comparison-n100-n150-n350
- selfhosting.sh – PassMark/Geekbench-Tabelle N100/N150/N305/5800H: https://selfhosting.sh/hardware/best-mini-pc/
- raidsize – Raspberry Pi 5 vs. Mini-PC (ASUS NUC 14 Essential N355: 4,1–6,5 W Idle, Ø 5,4 W; Pi-5-Betriebskosten): https://raidsize.com/blog/de/raspberry-pi-5-oder-mini-pc-homelab

**Preisvergleiche (Stand 09.12.2026)**
- Geizhals – Beelink EQ14, N150, 16 GB/500 GB, 399 € (2× 2,5-GbE-Specs): https://geizhals.de/beelink-eq14-a3830798.html
- Geizhals – Komplettsystem i3-N305 (ab 409 € / 529 €): https://geizhals.de/komplettsystem-intel-core-i3-n305-v132286.html
- Geizhals – Mini-PC Core 3 N355 (659 €): https://geizhals.de/mini-pc-barebone-komplettsystem-intel-core-3-n355-igp-diverse-grafikkarten-a3543263.html
- ServerDeals – M920q (163 € günstigst, Median 302 €): https://serverdeals.at/en/model/lenovo-thinkcentre-m920q
- ServerDeals – EliteDesk 800 G4 Mini (156 € günstigst, Median 279 €): https://serverdeals.at/en/model/hp-elitedesk-800-g4-mini
- ServerDeals – OptiPlex 7070 Micro (179 € günstigst, Median 284 €): https://serverdeals.at/de/model/dell-optiplex-7070-micro
- itsco – OptiPlex 7070 Micro i5-9500T, 8/256, 199 €: https://www.itsco.de/pc-dell-optiplex-7070-micro-intel-core-i5-9500t-6x-2-2ghz-43068.html
- idealo – Blackview MP60 N150 16/512, 329 €: https://www.idealo.de/preisvergleich/OffersOfProduct/207120367_-mp60-n150-16gb-ram-512gb-ssd-blackview.html
- idealo – Raspberry Pi 5 8 GB, 189 €: https://www.idealo.de/preisvergleich/OffersOfProduct/203479161_-5-8gb-raspberry-pi-foundation.html
- MiniPC Radar – Preis-/Verbrauchsübersicht (EQR6/EQR7/UM760): https://minipcradar.com/en/pricewatch/
- CWWK – N305/N100 4× i226-V Fanless ($317 / $273 Sale): https://cwwk.net/products/12th-gen-intel-firewall-mini-pc-alder-lake-i3-n305-8-core-n200-n100-fanless-soft-router-proxmox-ddr5-4800mhz-4xi226-v-2-5g

**Foren/Community (als Erfahrungswert markiert, nicht als Messbeleg)**
- ServeTheHome/Proxmox-Forum – Idle-Erfahrungen 8-Kern-AMD-Boxen (SER5 5,3–8,2 W, SER6/UM790 20–45 W): https://forum.proxmox.com/threads/suggesting-for-low-power-mini-pc.171830/
- Number13 – N150 mit Proxmox: 4,6 W headless, 5–6 W mit HA-VM, Kernel-6.11-Fix: zusammengefasst in https://www.starryhope.com/minipcs/intel-n100-vs-n150/
- Jeff Geerling – GMKtec G3 Plus (Idle 9,3 W, Geekbench 1.294/3.169): https://github.com/geerlingguy/sbc-reviews/issues/64
- eko.one.pl – GMKtec M5 Plus, 6,4 W Idle unter Linux: https://eko.one.pl/forum/viewtopic.php?id=25051
- Tweakers-Kommentare – 32-GB-SODIMM im N150 trotz 16-GB-Spec, 10–11 W mit 6 VMs: https://tweakers.net/reviews/13374/gmktec-nucbox-g3-plus-met-intel-n150-een-simpele-zuinige-en-goedkope-mini-pc.html
- Atlas-Research – Idle-Watt-Sammlung inkl. M90q/EliteDesk/SER5 (1 W ≈ 2,63 €/Jahr bei 0,30 €/kWh): https://laoujin.github.io/Atlas/research/2026-04-28-replacing-a-synology-nas-in-2026-hardware-os-migration-and-remote-access/hardware-platform-shortlist-for-an-always-on-box-in-2026/
- Stéphane Robert – OPNsense-Hardwareguide 2026 (N305-Appliance 280–360 €): https://www.stephane-robert.info/docs/homelab/materiel/mini-pc-opnsense-pfsense/
