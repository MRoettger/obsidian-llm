---
type: wissen
tags: [programmierung, formale-verifikation, theorem-proving, lean]
status: stabil
updated: 2026-12-10
created: 2026-11-28
title: "Lean – Beweisassistent und Programmiersprache"
url: https://lean-lang.org/
---

# Lean – Beweisassistent und Programmiersprache

> [Lean](https://lean-lang.org/) ist eine funktionale Programmiersprache **und** ein interaktiver Beweisassistent (Interactive Theorem Prover) in einem. Das Leitmotiv: *"Programming your proofs and proving your programs."*

```lean
/-- Jede Zahl größer 1 hat einen Primfaktor -/
theorem exists_prime_factor :
  ∀ n, 1 < n → ∃ k, IsPrime k ∧ k ∣ n := by
  ...
```

Lean prüft jede Zeile beim Tippen: Typ- und Indexsicherheit, Terminierung von Rekursion und Korrektheit von Beweisen werden zur **Compile-Zeit** verifiziert — ein Off-by-one-Fehler in einer Binärsuche kompiliert schlicht nicht.

---

## Woher kommt Lean?

| Jahr | Ereignis |
| ---- | -------- |
| 2013 | **Leonardo de Moura** startet das Projekt bei **Microsoft Research** (zusammen mit Soonho Kong). De Moura ist auch Hauptarchitekt des SMT-Solvers Z3. |
| Juni 2014 | Offizielle Version Lean 0.1. |
| Jan 2017 | Lean 3.0 — breite Adoption durch Mathematiker, Start von **Mathlib**. |
| 2018–2021 | Entwicklung von **Lean 4** (mit Sebastian Ullrich), erste Pre-Release Jan 2021. |
| Juli 2023 | Gründung der **Lean FRO** (Focused Research Organization), einem Nonprofit unter Convergent Research, finanziert von Simons Foundation, Sloan Foundation und Richard Merkin. |
| Sept 2023 | Lean 4.0 — seitdem **self-hosted**: ~90 % des Lean-Compilers sind selbst in Lean geschrieben. |

De Moura ist heute Vice President in der Automated-Research-Group von **AWS** und gleichzeitig Chief Architect der Lean FRO. Lean wird also nicht mehr von Microsoft, sondern von der FRO und einer sehr aktiven Community (Zulip, GitHub) weiterentwickelt.

---

## Wie funktioniert Lean?

Lean basiert auf **dependenter Typentheorie** (einer Variante des Calculus of Constructions mit induktiven Typen, Quotiententypen und einer impredikativen `Prop`-Universe). Typen sind damit ausdrucksstark genug, beliebige mathematische Aussagen *als Typen* zu formulieren — ein Beweis ist dann einfach ein Wert dieses Typs.

Die Pipeline beim Kompilieren:

1. **Parsing** → erweiterbarer Syntaxbaum
2. **Makro-Expansion** → hygiene Makrosystem
3. **Elaboration** → Übersetzung der freundlichen Syntax in die minimalistische Kernlogik
4. **Kernel-Check** → das kleine, vertrauenswürdige Herz prüft jeden Beweisterm
5. **Kompilierung** → effizienter C-Code

Der entscheidende Punkt ist das **Trusted Kernel**: eine kleine, unabhängig implementierbare Logik (de-Bruijn-Kriterium). Taktiken — die eigentliche Beweisautomatisierung — sind *nicht* Teil des vertrauenswürdigen Kerns. Es gibt unabhängige Kernel-Reimplementierungen in Rust und Lean, die gegeneinander kreuzgeprüft werden.

### Beweise schreiben: Taktiken

Beweise werden interaktiv im Editor (VS Code) geführt, Lean zeigt immer die offene *Proof Obligation* an:

- `rfl`, `simp` — Definitionalen Gleichungen und vereinfachende Umbildung
- `omega`, `lia` — lineare (Ganzzahl-)Arithmetik
- `induction`, `cases` — klassische Beweisschemata
- `grind` — die neue, SMT-inspirierte Automatisierung (seit v4.22): Kongruenz-Closure, E-Matching und Satelliten-Solver (Arithmetik, Ringe) kooperieren auf einem E-Graph
- `bv_decide` — entscheidet Bitvektor-Gleichungen komplett

### Metaprogrammierung

Parser, Elaborator, Taktiken und sogar der Codegenerator sind **in Lean selbst erweiterbar** — ohne den Kern umzubauen. Deshalb konnte Mathlib die Sprache faktisch mitwachsen lassen (eigene Notationen, eigene Beweisautomatisierung, Linter).

---

## Wofür wird Lean normalerweise genutzt?

**1. Formale Mathematik (der Hauptanwendungsfall).**
[Mathlib](https://github.com/leanprover-community/mathlib4) ist die gemeinschaftliche Mathematik-Bibliothek: über **280.000 formalisierte Theoreme, ~2,4 Mio. Zeilen, 750+ Beitragende**. Bekannte Projekte:

- **Liquid Tensor Experiment** — Peter Scholzes Grundlagen der kondensierten Mathematik, von Buzzard/Massot/Commelin formalisiert
- **Fermats letzter Satz** — Kevin Buzzards (Imperial College) laufendes Großprojekt
- Terence Tao nutzt Lean für kollaborative Mathematik

**2. Software- und Hardware-Verifikation.**
- **AWS Cedar** — die Autorisierungs-Policy-Sprache von AWS (Verified Permissions/Access) ist in Lean spezifiziert und verifiziert; ~100 Mio. differenzielle Random-Tests pro Nacht, ~5 µs pro Test gegen das Rust-Produktionsystem
- **SampCert** — verifizierte Differential-Privacy-Primitiven, deployed in AWS Clean Rooms, schneller als diffprivlib
- **LNSym** — symbolische Simulation von Armv8-Krypto-Code
- **Aeneas** — Rust-Verifikation via Übersetzung nach Lean

**3. KI für Mathematik.**
Google DeepMinds **AlphaProof** (IMO-Silber-Niveau 2024) nutzt Lean als Verifikations-Backend — nur so kann die KI selbst prüfen, ob ein gefundener Beweis stimmt. Das ist die eigentliche Superkraft: Lean macht Beweise **maschinenprüfbar** und damit für KI-Systeme als Reward-Signal nutzbar.

**4. Lehre.** Natural Number Game, Xena-Projekt, Unikurse (z. B. CMU seit 2015).

---

## Wie schreibt man mit Lean effizienten Code?

Lean 4 ist eine ernstzunehmende, **strenge** funktionale Sprache, deren Compiler direkten C-Code erzeugt — Benchmark-Ergebnisse liegen teils vor `ocamlopt` und GHC. Das Geheimnis: **Referenzzählung statt Garbage Collector**, kombiniert mit dem Paradigma **Functional But In-Place (FBIP)**.

### Das FBIP-Prinzip

Referenzzählung kennt den exakten Umgang jedes Objekts. Ist eine Liste, ein Array oder eine Hashtabelle **ungeteilt** (nur eine Referenz), schreibt Lean funktionale Updates destruktiv an Ort und Stelle — purer Code, imperatives Tempo:

```lean
-- map über eine ungeteilte Liste: keine einzige Speicher-Allokation
def map (f : α → β) : List α → List β
  | []    => []
  | a::as => f a :: map f as
```

### Praktische Regeln für schnellen Lean-Code

1. **Werte linear nutzen.** Arrays, die nur eine Referenz haben, werden von `Array.set`/`Array.swap` destruktiv mutiert statt kopiert. Mit `dbgTraceIfShared` lässt sich prüfen, ob eine Stelle im Programm wirklich ungeteilt ist.
2. **Tail-Rekursion statt Akkumulator-losen Rekursionen.** Selbst-Rekursion wird zu einem Loop kompiliert (Akkumulator-Stil nutzen).
3. **Ungeboxte Typen in heißen Pfaden.** `ByteArray`/`FloatArray` sind flache Arrays ohne Pointer-Indirektion; `Array UInt64` dagegen speichert boxed Werte. Für Indizes: `UInt64` kostet nichts, `Nat` ~30 %.
4. **Keine Tupel in heißen Schleifen** — multiple `let mut`-Variablen in `for`-Loops allokieren pro Iteration; rekursive Funktionen mit State als Argumente bleiben in Registern.
5. **Abstraktionsoverhead killen:** `@[inline]` und `@[specialize]` steuern Inlining/Spezialisierung — entscheidend bei "Türmen von Abstraktionen".
6. **Beweise ersetzen Laufzeit-Checks.** Das ist der eigentliche Trick:

```lean
/-- Liest Element i – ohne Bounds-Check zur Laufzeit:
    der Beweis h IST der Bounds-Check. -/
def get (a : Array UInt64) (i : Nat) (h : i < a.size) : UInt64 :=
  a[i]
```

Beweise werden vor der Codegenerierung **gelöscht** (proof erasure) — sie kosten zur Laufzeit exakt nichts, sparen aber die sonst nötigen Checks. Und: Wer die Korrektheit per Beweis abgesichert hat, kann danach **bedenkenlos aggressiv optimieren** — Refactoring und Micro-Optimierung werden risikofrei, weil der Beweis bei jedem Fehler sofort rot wird.

### Realistische Einordnung

Lean ersetzt nicht Rust oder C++ als Daily-Driver-Sprache. Die Effizienz ist das Mittel zum Zweck: Sie macht verifizierte Modelle schnell genug für differenzielles Testen gegen Produktionscode (Cedar) und ermöglicht bewiesene Optimierungen, wo eine falsche Zeile teuer oder gefährlich wäre (Kryptographie, Autorisierung, medizinische Systeme).

---

## Einsteigen

1. [lean-lang.org](https://lean-lang.org/) → Get Started → `elan`-Installer (Toolchain-Manager, wie `rustup`)
2. VS Code + **Lean 4 Extension** (Infos hover, Proof-State-Panel)
3. [Functional Programming in Lean](https://lean-lang.org/functional_programming_in_lean/) (Buch, auch als Print)
4. [Natural Number Game](https://adam.math.hhu.de/) — Beweisen als Spiel
5. [Mathlib Docs](https://leanprover-community.github.io/mathlib4_docs/) — die riesige Standardbibliothek

---

## Quellen

- [lean-lang.org](https://lean-lang.org/) — offizielle Website
- [Lean Language Reference: History](https://lean-lang.org/doc/reference/latest/Introduction/) — Chronologie, Selbst-Hosting, FRO
- [The Lean 4 Theorem Prover (System Description)](https://lean-lang.org/papers/lean4.pdf) — FBIP, C-Codegenerator, Referenzzählung
- [Lean Reference: Reference Counting](https://lean-lang.org/doc/reference/latest/Run-Time-Code/Reference-Counting/) und [Arrays](https://lean-lang.org/doc/reference/latest/Basic-Types/Arrays/) — Performance-Semantik
- [de Moura @ Amazon Science](https://www.amazon.science/blog/how-the-lean-language-brings-math-to-coding-and-coding-to-math) — AWS-Nutzung (Cedar, SampCert, LNSym)
- [de Moura @ CAV 2024](https://leodemoura.github.io/files/CAV2024.pdf) — Anwendungsübersicht
