---
type: wissen
tags: [homelab, proxmox, virtualisierung, home-assistant, docker]
status: lebend
updated: 2026-12-09
---

# Proxmox VE – Grundlagen und Zielbild (HAOS + Docker)

Was Proxmox VE ist, wie es technisch funktioniert, und wie daraus ein Host wird, auf dem Home Assistant OS und mehrere Docker-Dienste sauber nebeneinander laufen. Ergänzt [[Pi Setup-Übersicht]] und die übrigen Homelab-Notizen.

---

## 1. Kurzfassung

Proxmox VE (Virtual Environment) ist eine komplette Virtualisierungs-Plattform, die direkt auf der Hardware läuft – kein Windows, kein Desktop-Linux darunter. Sie ist quelloffen (AGPL, Teile GPL), basiert auf Debian und wird über eine Weboberfläche, eine REST-API und CLI-Werkzeuge bedient.

Der Kern: **ein physischer Rechner, viele voneinander isolierte Gäste.** Zwei Gasttypen:

| | VM (KVM) | LXC (Container) |
|---|---|---|
| Technik | volle Virtualisierung, eigener Kernel | Container, teilt den Host-Kernel |
| Startzeit | Sekunden bis ~20 s | ~1–7 s |
| RAM-Bedarf | eigener Kernel + Page-Cache, eher 0,5–1 GB Sockel | nur die Prozesse, ~100 MB |
| Isolation | sehr stark (eigene Kernel-Grenze) | gut, aber Kernel-Angriffsfläche gemeinsam |
| Geeignet für | HAOS, Docker-Host, fremde/komplexe Systeme | schlanke Einzeldienste (AdGuard, Reverse Proxy, Monitoring) |
| Live-Migration | ja | ja (mit Einschränkungen) |

Für dein Zielbild ist die entscheidende Erkenntnis: **Home Assistant OS läuft als VM, Docker läuft in einer eigenen VM.** LXC ist die Option für Dienstchen, die zu klein für eine ganze VM sind.

---

## 2. Wie es funktioniert

### 2.1 Aufbau des Hosts

- **Basis:** Debian GNU/Linux (bei VE 9.x: Debian 13 „Trixie"), eigener gepatchter Kernel (`pve`-Kernel, aktuell 7.0 als Default).
- **Virtualisierung:** KVM + QEMU für VMs (Hardware-Virtualisierung über VT-x/AMD-V), LXC für Container.
- **Management:** `pvedaemon`/`pveproxy` liefern die Web-UI auf Port 8006 (HTTPS). Alles, was die UI kann, geht auch über die REST-API – deshalb gibt es Terraform-Provider, Ansible-Module und Community-Skripte.
- **CLI:** `qm` (VMs), `pct` (Container), `pvesh` (API-Zugriff), `pvesm` (Storage), `vzdump` (Backup), `pveperf`, `pvecm`.
- **Konfiguration als Dateien:** `/etc/pve/` ist ein FUSE-Dateisystem (pmxcfs), das die Config clusterweit synchron hält – jede VM hat dort eine Textdatei, z. B. `/etc/pve/qemu-server/100.conf`. Dadurch ist alles lesbar, versionierbar und skriptbar.

### 2.2 Storage-Modell

Storage ist in Proxmox eine Abstraktion: Du legst „Storages" an und sagst pro Storage, was sie können (Disk-Images, Container-Rootfs, ISO, Backup, Templates).

Typische Einrichtung nach dem Installer:

| Storage | Unterbau | Typisch für |
|---|---|---|
| `local` | Verzeichnis auf dem Root-Dateisystem | ISOs, Templates, Backups |
| `local-lvm` | LVM-thin | VM-Disk-Images (thin provisioned) |
| `local-zfs` | ZFS (Pool, Datasets, zvols) | VM-Disks + Snapshots + Kompression |
| NFS/SMB | NAS | Backups, ISOs, gemeinsame Disk-Images |
| Ceph | verteilt | Cluster, HA – für einen Einzelhost irrelevant |

Für einen Einzelhost ist **ZFS auf einer NVMe** der bequemste Weg: Snapshots pro VM, Kompression, Prüfsummen, `zfs send`-Replikation. Preis: ZFS-ARC frisst RAM (Faustregel ~1 GB pro TB belegtem Speicher, mindestens 2–4 GB einplanen). Alternativ LVM-thin, sparsamer im RAM, aber ohne Snapshots auf Blockebene in gleicher Qualität.

Wichtig: **Snapshots liegen auf demselben Datenträger.** Sie retten vor Fehlkonfiguration, nicht vor einem sterbenden Laufwerk. Ein echtes Backup geht auf ein zweites Medium.

### 2.3 Netzwerk

- **`vmbr0`** ist eine Linux-Bridge, an die der physische NIC gehängt wird. Jeder Gast bekommt eine virtuelle NIC in diese Bridge – er verhält sich wie ein Gerät im LAN, mit eigener MAC und IP.
- Weitere Bridges (`vmbr1`, …) für getrennte Netze, VLAN-Tagging pro Gast oder pro Bridge.
- **SDN** (Software Defined Networking) für komplexere Setups: Zonen, VNets, WireGuard- und BGP-Fabrics. Für ein Heimnetz Overkill.
- **Firewall:** Proxmox bringt eine optionale, pro VM/LXC konfigurierbare Firewall mit (nftables). Im Heimnetz meist aus, weil die FRITZ!Box davor steht.
- **Kein NAT im Default:** Gäste sind direkt im LAN. Erreichbarkeit von außen löst du weiter über WireGuard, nicht über Portfreigaben – siehe [[Pi Firewall-Strategie]] und [[Pi Reverse Proxy]].

### 2.4 Betriebsfunktionen, die den Unterschied machen

- **Snapshots** pro VM/Container, in Sekunden, mit Rollback. Vor jedem Update machbar.
- **Backup (vzdump):** geplante, komprimierte Backups pro Gast, mit Retention (`keep-last`, `keep-daily` …), optional inkrementell über Proxmox Backup Server (PBS, deduplizierend).
- **Templates & Klone:** Ein Debian-13-Grundsystem einmal einrichten, als Template speichern, daraus vollwertige oder verlinkte Klone ziehen.
- **Cloud-init:** IP, SSH-Key, User, Hostname beim ersten Boot automatisch setzen – die Basis für reproduzierbare VMs.
- **Guest Agent (`qemu-guest-agent`):** sauberer Shutdown aus der UI, korrekte IP-Anzeige, konsistente Backups/Freeze.
- **Live-Migration & HA:** im Cluster Gäste ohne Ausfall verschieben, bei Node-Ausfall neu starten. Für einen Host nicht relevant, aber der Grund, warum Proxmox im Enterprise-Betrieb steht.
- **Monitoring:** Graphite/InfluxDB-Export, SNMP, Mail-Alerts, seit 9.x auch strukturierte Log-Ansichten und APT-History in der UI.

### 2.5 Version und Lizenzmodell

- Aktuell: **Proxmox VE 9.3**, veröffentlicht am 25.11.2026 (Debian 13.8, Kernel 7.0, QEMU 11.1, LXC 7.0, ZFS 2.4).
- **Proxmox VE ist kostenlos nutzbar**, voller Funktionsumfang, ohne Lizenzschlüssel. Ohne Abo nutzt man das `pve-no-subscription`-Repository (stabil, aber nicht enterprise-kuratiert) und bekommt beim Login einen Hinweisbanner.
- **Enterprise-Repository** gibt es mit Abo. Preise pro Sockel und Jahr (Stand 2026, netto): Community 120 €, Basic 370 €, Standard 550 €, Premium 1.100 €. Das Community-Abo ist explizit für Homelab/Lernumgebungen gedacht – der einzige praktische Unterschied zum Gratisbetrieb sind kuratierte Updates ohne Banner.
- Kein Feature-Gating: Es gibt keine „Pro"-Version mit abgeschalteten Funktionen.

---

## 3. Was der Sinn dahinter ist

Der Nutzen ist nicht „Virtualisierung ist cool", sondern vier konkrete Probleme, die ein Pi-für-Pi-Setup nicht löst:

1. **Konsolidierung.** Ein x86-Mini-PC mit 16 GB RAM und 1 TB NVMe ersetzt 3–4 Raspberry Pis. Weniger Netzteile, weniger SD-Karten, weniger Patch-Zyklen, ein Ort für Backups.
2. **Isolation mit Rollback.** Jeder Dienst bekommt seine eigene Grenze. Wenn ein Update eine App zerlegt, rollst du den Snapshot zurück, statt das ganze System neu aufzusetzen. Auf einem Pi mit Docker teilen sich alle Dienste einen Kernel, einen Docker-Daemon und ein Dateisystem.
3. **Reproduzierbarkeit.** Template + Cloud-init + Compose-Datei = ein Dienst ist in Minuten wieder da. Das ist der eigentliche Gewinn gegenüber „irgendwie gewachsen".
4. **Saubere Zuständigkeiten.** HAOS bleibt HAOS (mit Supervisor und Add-ons), Docker bleibt Docker. Nichts muss verbogen werden, damit beides auf einer Kiste läuft.

Der Preis dafür, ehrlich benannt: **ein Single Point of Failure.** Fällt der Host aus, sind HA und alle Dienste gleichzeitig weg. Auf dem Pi verteilt sich das Risiko auf mehrere Geräte. Deshalb gehören in so ein Setup ein zweites Backup-Medium und idealerweise ein Plan B für HA (siehe Abschnitt 7).

---

## 4. Voraussetzungen und Grenzen (wichtig für dein Setup)

- **Kein Raspberry Pi.** Proxmox VE unterstützt x86_64 (Intel VT-x / AMD-V) und offiziell arm64 nur auf NVIDIA Grace-Hopper/Vera-Plattformen. Ein Pi 4/5 läuft nicht als Proxmox-Host. Dein bestehender Pi bleibt also entweder als Zweitgerät (z. B. als Backup-Ziel, DNS, VPN-Endpunkt) oder wird ersetzt.
- **Hardware-Minimum:** 64-bit-CPU mit VT-x/AMD-V, 2 GB RAM für den Host selbst, eine NIC, SSD/NVMe. Praktisch sinnvoll für dein Zielbild: 4 Kerne, 16 GB RAM, 512 GB–1 TB NVMe.
- **Consumer-SSD ohne Power-Loss-Protection** ist für ein Homelab okay, aber ZFS mag es nicht, wenn der Cache bei Stromausfall verloren geht. Eine kleine USV ist die günstigste Versicherung.
- **Grafik/PCIe-Passthrough** (GPU für Immich-ML, Coral-TPU) braucht IOMMU und ist fummelig. Erst planen, wenn der Bedarf da ist.
- **Funk und Bluetooth:** Eine VM hat kein WLAN. Wenn HA Bluetooth braucht, per USB-Dongle-Passthrough, nicht über den Host-Adapter.

---

## 5. Zielbild: HAOS + Docker parallel

### 5.1 Die Aufteilung

```
Proxmox VE Host (192.168.x.x:8006)
├── VM 100  Home Assistant OS       2 vCPU / 4 GB / 32 GB   UEFI, q35, USB-Passthrough
├── VM 101  docker-host (Debian 13) 4 vCPU / 8 GB / 100 GB  Docker Engine + Compose
│    ├── paperless-ngx (+ postgres, valkey)
│    ├── mealie
│    ├── uptime-kuma
│    ├── portainer
│    └── caddy/traefik (Reverse Proxy, optional)
├── LXC 200  adguard                1 vCPU / 512 MB
├── LXC 201  monitoring-agent       optional
└── Storage: local-zfs (VM-Disks) + Backup-Storage (USB/NAS)
```

### 5.2 Warum HAOS als VM und nicht als Container

Home Assistant OS ist ein **Appliance-Image**: eigenes, minimales Linux mit Home Assistant Core, Supervisor und Add-on-Verwaltung. Es ist genau dafür gebaut, in einer VM zu laufen (offiziell unterstützt: Proxmox, ESXi; Image `haos_ova-x.y.qcow2`). Der Supervisor verwaltet Add-ons, Updates und Snapshots von HA – das funktioniert nur im OS-Image vollständig.

Ein „Home Assistant Container" (Core only) wäre möglich, kostet aber Supervisor, Add-ons und HA-eigene Backups. Nicht sinnvoll, wenn das Ziel HAOS ist.

Wichtig für die VM:

- **UEFI (OVMF)** statt SeaBIOS – HAOS bootet nicht per Legacy-BIOS.
- **q35** als Maschinentyp, **VirtIO SCSI single** als Controller, Disk-Cache `none`/`writeback` je nach Storage.
- **MAC-Adresse notieren und nie ändern.** HA identifiziert die Instanz unter anderem darüber; eine neue MAC = neue Entität, potenziell onboarding.
- **Guest Agent aktivieren** (im Image enthalten).
- **Feste IP** besser per DHCP-Reservierung in der FRITZ!Box auf die VM-MAC als im HA-OS selbst – dann bleibt die Adresse auch nach einem HAOS-Reset gleich.
- **USB-Passthrough** für Zigbee/Z-Wave/Bluetooth-Sticks per Device-ID (`qm set 100 -usb0 host=1a86:55d4`), nicht per Port. Nach Umstecken braucht es einen vollständigen Shutdown der VM, Hotplug ist unzuverlässig.

### 5.3 Warum Docker in einer eigenen VM und nicht im LXC oder auf dem Host

| Variante | Pro | Contra | Urteil |
|---|---|---|---|
| Docker **auf dem Proxmox-Host** | ein System weniger | Docker und Proxmox teilen sich Pakete, iptables, cgroups; Updates können den Host zerlegen; kein Rollback; vom Hersteller nicht vorgesehen | **Nein** |
| Docker in **LXC** | ~1/6 RAM, 2–3× schnellerer Start, weniger Disk (messbar) | braucht `nesting=1` und `keyctl=1`, sonst startet kein Container; OverlayFS/AppArmor-Eigenheiten; Snapshots von laufenden Containern unzuverlässig; Backup/Quota-Überraschungen; jede Docker-Version kann brechen | nur für Kleinkram |
| Docker in **VM** | eigener Kernel, Updates gefahrlos, Snapshots/Backups konsistent, Portainer/Compose wie gewohnt, Proxmox-Empfehlung | ~500–700 MB RAM Sockel, ~10 s längerer Start | **Standard** |

Bei 16 GB RAM ist der RAM-Nachteil der VM irrelevant. Die Empfehlung ist eindeutig: **Docker in eine Debian-VM.**

### 5.4 Die eigentliche Kunst: nicht alles doppelt bauen

HA-Add-ons **sind** Docker-Container – der Supervisor startet sie intern. Wer Zigbee2MQTT, Mosquitto, Node-RED oder ESPHome als Add-on in HAOS laufen lässt, hat sie schon containerisiert. Sie zusätzlich in die Docker-VM zu ziehen, bedeutet doppelte Verwaltung, doppelte Backups und eine kaputte Add-on-Integration.

**Split-Kriterium:**

| Gehört zu HA (Add-on in HAOS) | Gehört in die Docker-VM |
|---|---|
| Zigbee2MQTT, Z-Wave JS | Paperless-ngx |
| Mosquitto (MQTT) | Mealie |
| ESPHome | Immich |
| Node-RED | Uptime Kuma |
| Matter/Thread-Border-Router | Portainer, Watchtower |
| HA-eigene Integrationen mit Add-on | Reverse Proxy, Gitea, Vaultwarden … |

Regel: **Alles, was eine HA-Integration mit Supervisor-Anbindung ist, bleibt in HAOS.** Alles, was eine eigenständige Web-App mit eigener Datenbank ist, gehört in die Docker-VM. Das deckt sich mit dem, was auf dem Pi heute schon als Compose-Stack läuft.

---

## 6. Umsetzung, Schritt für Schritt

### 6.1 Host aufsetzen

1. Hardware: Mini-PC (N100/N305/Ryzen-Embedded), 16 GB RAM, NVMe, 2,5-GbE optional. BIOS: VT-x/IOMMU an, UEFI-Boot.
2. Proxmox-VE-ISO (9.3) auf USB, installieren. Dateisystem: ZFS (single disk, `ashift=12`, Kompression `lz4`/`zstd`) – oder LVM-thin, wenn RAM knapp ist.
3. Host-Basics: feste IP oder DHCP-Reservierung, Hostname (`pve.home.arpa` o. ä.), Zeitzone, Root-Passwort/SSH-Key, `pve-no-subscription`-Repo aktivieren, `apt full-upgrade`.
4. Zwei Nutzer anlegen: `root@pam` nur für Administration, dazu einen eigenen PAM-User und ggf. einen API-Token für Skripte/Ansible.
5. Backup-Storage einbinden (USB-SSD oder NAS per NFS), Backup-Job anlegen: täglich, `zstd`, `keep-daily=7`, `keep-weekly=4`.

### 6.2 HAOS-VM

1. `haos_ova-<version>.qcow2.xz` von der HA-Downloadseite holen, entpacken, auf den Host nach `/var/lib/vz/template/iso/` oder ein ISO-Storage legen.
2. VM anlegen: **OVMF/UEFI** (EFI-Disk anlegen), **q35**, 2 vCPU (`host`-CPU-Typ), 4 GB RAM (2 GB Minimum, 4 GB für Add-ons), 32 GB Disk, VirtIO SCSI, `vmbr0`.
3. Import: `qm importdisk <vmid> haos_ova-x.y.qcow2 local-zfs`, Disk als `scsi0` einbinden, Boot-Reihenfolge setzen, EFI-Disk als `efidisk0` mit `pre-enrolled-keys=0`.
4. MAC notieren → DHCP-Reservierung. Starten, `http://<ip>:8123`, Onboarding.
5. Danach: Guest Agent prüfen, USB-Stick(s) per Device-ID durchreichen, HA-Backup-Ziel einrichten (z. B. SMB/NFS-Share oder Proxmox-Backup).
6. Alternative für Bequeme: das Community-Skript `haos-vm` aus `community-scripts/ProxmoxVE` erledigt Schritt 2–3 inkl. CPU-Modell-Erkennung. Danach trotzdem selbst prüfen: UEFI, q35, MAC, Disk-Größe.

### 6.3 Docker-VM

1. Debian-13-Cloud-Image als Template, VM daraus klonen (4 vCPU, 8 GB, 100 GB), Cloud-init setzt User, SSH-Key, IP.
2. Docker Engine + Compose-Plugin aus dem offiziellen Docker-Repo (nicht die Debian-Pakete, die sind zu alt).
3. Daten **nie** im Container, sondern in Bind-Mounts unter `/srv/apps/<dienst>/data` – dann sind Backups und Umzüge trivial.
4. Ein `compose.yaml` pro Dienst in eigenem Verzeichnis, feste Image-Tags statt `:latest` (siehe [[Pi Setup-Übersicht]]).
5. Reverse Proxy in derselben VM, Zugriff von außen nur über WireGuard – vgl. [[Pi Reverse Proxy]].
6. Backup: restic aus der VM heraus auf dasselbe Ziel wie die Proxmox-Backups, plus `vzdump` der ganzen VM. Zwei Ebenen, weil `vzdump` die VM als Ganzes sichert und restic die App-Daten feiner und schneller wiederherstellbar hält – vgl. [[Pi Backup-Migration Restic]].

### 6.4 Migration vom Pi

1. Zielbild pro Dienst festlegen: Add-on, Docker-VM oder eigener LXC.
2. Compose-Stacks 1:1 übernehmen, Pfade auf `/srv/apps/...` umbiegen.
3. Daten migrieren: Bei Paperless den dokumentierten Export/Import-Weg nutzen (nicht die Postgres-Datenbank roh kopieren), bei Mealie das ZIP-Backup, bei Uptime Kuma den SQLite-Dump im gestoppten Zustand.
4. Nach erfolgreicher Migration eine Woche parallel laufen lassen, dann Pi-Dienste abschalten.
5. Pi behalten als: DNS/AdGuard (wenn du DNS vom Virtualisierungs-Host trennen willst), Backup-Ziel, oder Notfall-HA.

Details zu den einzelnen Diensten: [[Pi Mealie]], [[Pi Uptime Kuma]], [[Pi Paperless Gmail-Import]].

---

## 7. Ressourcen- und Risikoplanung

### 7.1 Beispielbelegung auf 16 GB

| Gast | vCPU | RAM | Disk |
|---|---|---|---|
| Host + ZFS-ARC | – | 3–4 GB | 32 GB |
| HAOS | 2 | 4 GB | 32 GB |
| docker-host | 4 | 6 GB | 100 GB |
| 2–3 LXCs | je 1 | je 0,5 GB | je 8 GB |
| Reserve | – | ~1 GB | – |

Passt mit Luft. Bei 8 GB RAM wird es eng: dann HAOS 2 GB, Docker-VM 4 GB, keine Reserve für Immich-ML.

### 7.2 Typische Fehler

- **Snapshots als Backup missverstanden.** Gleiche Platte, gleicher Ausfall.
- **HAOS-MAC geändert** → HA wacht als „neue" Instanz auf, Entitäten und Onboarding brechen.
- **HAOS-Disk verkleinert** – geht nicht. Lieber großzügig starten (32 GB) und später vergrößern.
- **Docker im LXC ohne `nesting=1`** – Container starten nicht, Fehlersuche dauert.
- **`/etc/pve` per Editor „reparieren"** – pmxcfs ist ein Cluster-FS; Änderungen über UI/CLI, nicht per `sed` auf laufenden Dateien.
- **ZFS-ARC zu knapp** → Swap/Thrashing, alles wirkt langsam.
- **Ein Host, keine USV, kein zweites Backup-Medium** → genau das Szenario, das die Konsolidierung gefährlich macht.

---

## 8. Empfehlung

1. **Proxmox auf neuem x86-Mini-PC**, 16 GB RAM, 1 TB NVMe, ZFS, tägliches Backup auf externes Medium.
2. **HAOS als UEFI-VM**, 2 vCPU / 4 GB / 32 GB, MAC fixiert, USB-Sticks per Device-ID, HA-eigene Backups zusätzlich zu `vzdump`.
3. **Docker in einer Debian-13-VM**, 4 vCPU / 8 GB, Compose-Stacks mit festen Tags, Daten als Bind-Mounts, restic-Backup.
4. **LXC nur für Kleinstdienste** (AdGuard, Monitoring), nichts mit Docker darin.
5. **Pi als Zweitgerät behalten** für DNS, Backup-Ziel oder Notfall-HA – nicht sofort abschaffen.

Offene Entscheidungen, bevor es losgeht: Zielhardware und Budget, ob ein NAS als gemeinsames Backup-Ziel kommt, und ob der Pi bleiben soll (dann bleibt AdGuard dort, sonst als LXC).

---

## 9. Quellen

- Proxmox VE Roadmap und Release Notes 9.3 (25.11.2026): https://pve.proxmox.com/wiki/Roadmap
- Proxmox VE System Requirements: https://pve.proxmox.com/wiki/System_Requirements
- Proxmox VE FAQ (Architektur, CPU-Support): https://pve.proxmox.com/pve-docs/chapter-pve-faq.html
- Proxmox Subscription-Preise: https://proxmox.com/en/products/proxmox-virtual-environment/pricing/
- Home Assistant – Alternative Installationen (Proxmox/VM): https://www.home-assistant.io/installation/alternative/
- Home Assistant OS – Virtual-Machine-Builds (QCOW2, UEFI-Pflicht): https://contributors.home-assistant.io/os/operating-system/virtual-machine/
- Community Scripts – `haos-vm`: https://community-scripts.org/scripts/haos-vm
- Docker in LXC vs. VM, Messvergleich 11/2026: https://tunnelnet.com/guides/docker/docker-on-proxmox-vm-vs-lxc/
