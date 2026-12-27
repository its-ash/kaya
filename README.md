# Triage

Interactive human body symptom checker with visual zoom and offline English & Hindi decision trees.

**[Website](https://triage.itsash.in)** · **[Download APK](https://github.com/its-ash/triage/releases/latest/download/triage.apk)** · Get it in **[Ash Store](https://store.itsash.in)**

## Features

- **Interactive Front & Back Human Body**: Tap any anatomical zone to smoothly zoom in and pinpoint exact sub-parts.
- **Visual Decision Tree Engine**: Step-by-step illustrated symptom cards narrow down causes in 3 to 5 taps.
- **Emergency Red-Flag Short-Circuit**: Immediately flags urgent medical patterns with clear emergency guidance and one-tap emergency dialing.
- **Bilingual English & Hindi**: Switch seamlessly between English and हिन्दी across the entire body map, questions, and condition guides.
- **Detailed Condition Guides**: Plain-language overview, matched symptom reasoning, safe home-care steps, warning signs, and recommended specialist.
- **100% Offline & Private**: Check history stays strictly on your device with one-tap doctor visit summary copy.

## Install

- **Ash Store**: install [Ash Store](https://store.itsash.in) once, then install and update Triage from it.
- **APK**: download the [latest APK](https://github.com/its-ash/triage/releases/latest/download/triage.apk) on your phone and open it. Allow your browser to install unknown apps if Android asks.

Requires Android 8.0 (API 26) or newer.

## Develop

Needs Flutter ≥ 3.44 and the shared theme package at `../theme`.

```bash
make run      # run on a connected device
make test     # flutter analyze + unit/widget tests
make build    # release APK
make deploy   # bump version, build, tag, push, GitHub release (see store.mk)
```

## Release

`make deploy` follows the Ash Store kit (`store.mk`, `store.json`): it bumps the
version in `pubspec.yaml`, builds, commits, tags `vX.Y.Z`, pushes, and publishes
a GitHub release with `triage.apk`. Ash Store and the website pick up the new
version from that release.

## Project layout

```
kaya/
├── assets/
│   ├── data/          # Bilingual decision trees, body regions, and conditions JSON
│   ├── icon/          # Vector launcher icon SVGs + 1024px exports
│   └── images/        # 3D body front/back, zoomed region visuals, and symptom cards
├── lib/
│   ├── engine/        # Pure Dart decision tree models, repository, validator, session
│   ├── l10n/          # English + Hindi UI strings and locale controller
│   ├── screens/       # Body explorer, triage flow, result, history, guide, settings
│   ├── state/         # Local check history store (SharedPreferences)
│   └── widgets/       # Zoomable interactive body map, hotspot pins, symptom visual cards
└── test/              # Knowledge-base integrity, engine logic, and widget tests
```

## License

MIT.

Built by [itsash.in](https://itsash.in).
