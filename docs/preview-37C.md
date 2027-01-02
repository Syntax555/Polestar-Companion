# Polestar Companion · Developer Preview 0.22.0-preview.1

**Private owner review only. Keine Freigabe für den Spielbetrieb oder die Weitergabe.**

| Check · Prüfung | Decision · Ergebnis |
|---|---|
| Forever 71619, any mismatch or uncertain channel | **STOP.** Do not install. Nicht installieren. |
| Forever 1.60.1 / 70790 / 16001 | Offline reference only. Nur Referenz für Simulationen. |
| Polestar 0.5.1 | Optional, unmodified release. Verify archive and packs against the [build matrix](build-matrix-37B.md). Keine Testversion von Polestar verwenden. |
| Companion | [Candidate manifest and SHA-256](preview-37C.json) · [Draft notes](release-notes-37C.md) · [Phase decision](phases/37C.md) |

## enUS · Private diagnostic check

**No client is approved today.** Stop before installation. The following procedure is for a future, explicitly authorized check on an isolated test installation with a disposable character. This independent addon has no official affiliation with Polestar.

1. Confirm the exact approved client, host and archive. Run the PowerShell command below and compare the SHA-256 result with the candidate manifest. GitHub source archives, previous field kits and full development builds cannot substitute for this ZIP.
2. Close the game. Back up the test installation privately, including `WTF`. Move existing `PolestarCompletionist` and `PolestarCompanion` folders outside `Interface/AddOns`. Keep all saves untouched. This preview cannot upgrade or migrate existing saves.
3. Extract the verified ZIP into `Interface/AddOns`. Check the layout below and the title **Polestar Companion (Developer Preview)**. Stop on any duplicate, warning or mismatch. Never force-load, edit a TOC or change Polestar.
4. After entering the world, run `/pcdiag`. Check the markers below, then compare the reported host and pack states with the installation. Unloaded packs may stay unloaded. The command should leave the guide, tabs, arrow and pins alone. On an unexpected result, stop. Even two ready readers grant no gameplay approval.
5. Optionally use `/pcdiag export` outside combat to copy the local report. If the copy window is unavailable, check local chat. Nothing is sent automatically.
6. **Disable and roll back.** Disable the preview in the AddOns list and fully exit. Move its folder out of AddOns. Restore only the previous addon folder if one was present. Leave the original saves and Polestar files intact. If history differs on return, stop and preserve both copies privately. Never overwrite an uncertain save.

## deDE · Privater Diagnosetest

**Derzeit ist kein Client freigegeben.** Vor der Installation anhalten. Die folgenden Schritte gelten erst nach ausdrücklicher Genehmigung für eine getrennte Testinstallation mit einem Testcharakter.

1. Prüfe Client, Polestar-Version und ZIP-Datei. Vergleiche den SHA-256-Wert mit dem Manifest. Verwende ausschließlich die unten genannte Datei. Das Quellcodearchiv von GitHub eignet sich dafür nicht.
2. Schließe das Spiel. Sichere die Testinstallation einschließlich `WTF` privat. Verschiebe vorhandene Ordner namens `PolestarCompletionist` oder `PolestarCompanion` aus `Interface/AddOns`. Diese Vorschau ist kein Upgrade. Lass alle Spielstände unverändert.
3. Entpacke die geprüfte ZIP-Datei in `Interface/AddOns`. Prüfe die Ordnerstruktur und den Titel **Polestar Companion (Developer Preview)**. Bei doppelten Ordnern, Warnungen oder Abweichungen sofort abbrechen. Erzwinge das Laden nicht. Ändere weder TOC-Dateien noch Polestar.
4. Gib nach dem Betreten der Welt `/pcdiag` ein. Vergleiche die folgenden Angaben sowie den Status von Polestar und den Datenpaketen mit deiner Installation. Der Befehl soll weder Datenpakete nachladen noch Guide, Tabs, Pfeil oder Kartenmarkierungen ändern. Bei Abweichungen abbrechen. Auch der Status `ready` gibt die Routenführung nicht frei.
5. Optional kannst du außerhalb des Kampfes mit `/pcdiag export` den Bericht lokal kopieren. Falls sich kein Kopierfenster öffnet, prüfe den lokalen Chat. Es erfolgt kein automatischer Versand.
6. **Deaktivieren und zurücksetzen.** Deaktiviere die Vorschau in der Addon-Liste und beende das Spiel vollständig. Verschiebe den Vorschauordner aus `AddOns`. Stelle nur den zuvor verwendeten Addon-Ordner wieder her, sofern vorhanden. Lass die ursprünglichen Spielstände und Polestar-Dateien unverändert. Fehlt Fortschritt, brich ab und sichere beide Stände getrennt.

### Checksum and expected layout · Prüfsumme und Ordnerstruktur

```powershell
Get-FileHash -Algorithm SHA256 .\PolestarCompanion-0.22.0-preview.1.zip
```

```text
Interface/AddOns/PolestarCompanion/
    PolestarCompanion.toc
    PolestarCompanion_Camelot.toc
    … Lua files listed in the manifest
```

Expect version `0.22.0-preview.1`, `phase=37C`, `alpha=blocked field=yes`, `variant=standard` or `variant=Camelot`, and `storage=omitted scheduler=omitted`. With matching inputs and both packs already loaded, expect `client=match` and `QuestDB=ready Codex=ready`. On an unreadable or different client, expect `QuestDB=skipped Codex=skipped`. **Stop immediately on mismatch. Bei einem unbekannten oder abweichenden Client sofort abbrechen.**

## Future Completionist trial · Späterer Completionist-Test

**Workflow diagram from full-build simulations only. These controls are absent from this preview.** Das Schema zeigt den simulierten Ablauf der Vollversion. Diese Schaltflächen fehlen in der Vorschau.

```text
Settings → AddOns → Polestar Companion    or    Polestar Companion button at left
                       ↓
         Settings / Einstellungen → Save / Speichern (optional)
                       ↓
         Start / Starten → one chapter in Polestar’s guide
                       ↓
         Follow / Folgen → automatic updates to this active chapter
                       ↓
         Pause / Pausieren ⇄ Resume / Fortsetzen
                       ↓
         Stop / Stoppen → Return / Zurück (explicit, when safe)
```

The released [Guide API v1](decisions/033-native-presentation.md#capability-audit) offers no documented menu row beside Free Mode. The full build checks for the game settings API and falls back to the left-side button if registration fails. Polestar owns the window and navigation. The optional progress snapshot is absent on 0.5.1. A manual tick gives no credit. [Control tests](controls-37A.md) used simulated clients.

Only with a separate approved gameplay build, select an ordinary guide first. Check that **Start** activates one chapter and **Follow** permits updates to its own steps as you personally accept, progress and turn in a safe quest. Switching guides or entering Free Mode must end automatic updates. **Stop** should leave the tab alone. **Return** requests the previous guide separately.

- **Fresh character** · Compare a known safe offer with the actual log. After acceptance, check the objective count and the hand-in step without using a command at every step.
- **Scattered history** · On another disposable character, verify the current level, location, active log and past credit. A completed quest must stay credited. Unknown and mutually exclusive work must remain distinct.

Erst mit einer separat freigegebenen Spielversion einen normalen Guide wählen. Öffne **Einstellungen → AddOns → Polestar Companion** oder bei fehlender Registrierung die Schaltfläche links. Neben Free Mode gibt es keinen dokumentierten Menüeintrag für Companion. Prüfe mit einem neuen Testcharakter die manuelle Annahme, den Zielzähler und die Abgabe. Prüfe mit einem zweiten Charakter, ob frühere Abschlüsse, Stufe und aktive Quests berücksichtigt werden. Ein Wechsel zu einem anderen Guide oder zu Free Mode muss automatische Aktualisierungen beenden.

**Still open.** No live approval for either manifest, language, layout, guide navigation, save transfer, rollback or frame cost. [Phase 37B](phases/37B.md) records performance regressions and missing tests, including Alliance Skyborne in Elwynn, dungeon access and raid play. Worldwide accounting includes 396 unresolved IDs. No all-quest guarantee, single-clear promise, XP optimization, Speed Leveling or verified endgame route.

**Offen bleiben** unter anderem beide TOC-Varianten und Sprachen im Spiel, Navigation, Datenübernahme, Wiederherstellung, Leistung, Allianz-Skyborne in Elwynn sowie Dungeons und Schlachtzüge. Für 396 Quest-IDs fehlen eindeutige Daten. Es gibt keine Garantie für alle Quests oder einen einzigen Dungeon-Durchlauf. XP-Optimierung, Speed Leveling und geprüfte Endgame-Routen stehen nicht zur Verfügung.

## Private feedback · Private Rückmeldung

Keep this local until sharing is approved. Include only reviewed diagnostic fields. Exclude names, IDs identifying people, coordinates, paths, raw errors, screenshots and SavedVariables. Vor einer genehmigten Weitergabe alle persönlichen Angaben entfernen. Keine Spielstände, Screenshots oder Rohprotokolle weitergeben.

```text
Candidate version and SHA-256 / Version und Prüfsumme =
Client build, interface, locale, variant / Build, Interface, Sprache, TOC =
Host and pack status from /pcdiag / Polestar und Datenpakete laut /pcdiag =
Steps to reproduce / Schritte zum Nachstellen =
Expected / Erwartet =
Observed / Beobachtet =
Severity and impact / Schweregrad und Auswirkung =
Disabled and rolled back safely? / Sicher deaktiviert und zurückgesetzt? =
```
