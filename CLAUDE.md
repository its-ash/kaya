# Triage

Offline bilingual (English & Hindi) interactive human body symptom checker built with Flutter and `../theme`.

## Overview

- Users select any region on an interactive front/back 3D human body illustration.
- Tapping a region smoothly zooms in and presents detailed sub-part hotspots plus zoomed regional anatomy artwork.
- A deterministic JSON-driven decision tree walks users through illustrated symptom questions, short-circuiting immediately on emergency red flags.
- Results show matched condition details, reasoning chain, urgency badge, safe home-care tips, doctor warning signs, specialist type, and differential possibilities.
- Check history is stored locally on device (`SharedPreferences`). No backend or tracking.

## Code layout

- `assets/data/knowledge_base.json`: Full bilingual (`en` + `hi`) body regions, 34 sub-parts, branching decision trees, and 60+ conditions.
- `assets/images/body/`: Front and back 3D human body illustrations (`body_front.webp`, `body_back.webp`).
- `assets/images/regions/`: Zoomed regional anatomy visuals (`region_*.webp`).
- `assets/images/symptoms/`: Visual symptom option cards (`sym_*.webp`).
- `lib/engine/`: Models, JSON loader, graph validator, and `TriageSession` decision-tree state machine.
- `lib/l10n/`: `AppLang` (`en`/`hi`), `LocaleController`, and `KayaL10n` UI copy.
- `lib/widgets/`: `InteractiveBodyMap` (animated `Matrix4` zoom + calibrated polygons/pins), `SubPartSheet`, `SymptomOptionCard`, `UrgencyBadge`.
- `lib/screens/`: `HomeShell`, `BodyExplorerScreen`, `TriageFlowScreen`, `ResultScreen`, `HistoryScreen`, `GuideScreen`, `ConditionDetailScreen`, `SettingsScreen`.

## Commands

```bash
make run    # Run on connected Android device
make test   # flutter analyze && flutter test
make build  # Release APK
```

## Release

Managed by `store.mk` — run `make deploy` from `kaya/`.
