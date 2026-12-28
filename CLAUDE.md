# Kaya (`com.itsash.kaya`)

Offline bilingual (English & Hindi) interactive 360° 3D human body symptom checker built with Flutter and `../theme`.

## Features & Architecture

- `lib/widgets/body_3d_stage.dart` + `lib/widgets/interactive_body_map.dart`: 120 Hz `RepaintBoundary`-isolated 360° rotatable volumetric 3D human anatomy engine with inertia fling, X-Ray internal organ mode (brain, spine, lungs, heart, liver, stomach, kidneys, digestive tract), 3D projected hotspot pins, and HD regional close-up lens toggle.
- `assets/data/knowledge_base.json`: 11 regions, 60 granular anatomical sub-parts, 113 multi-step branching bilingual (`en` + `hi`) clinical decision-tree nodes, and 103 conditions.
- `lib/engine/triage_session.dart` + `lib/screens/triage_flow_screen.dart`: Multi-question symptom branching + 5-dimension clinical context interview (1–10 VAS severity slider, duration, onset pattern, symptom character, triggers & systemic modifiers) with automatic clinical urgency escalation.
- `lib/screens/result_screen.dart` + `lib/state/history_store.dart`: Explainable reasoning path, medicines reference, homemade remedies, warning signs, differential possibilities, and copyable bilingual doctor summary.

## Release

Managed by `store.mk` — run `make deploy` from `kaya/`.
