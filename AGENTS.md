# Agent instructions

## Project

Sleepy3 is a Flutter Android app for zero-friction sleep tracking: one large action button
that switches between Sleep and Wake, an optional nightly reminder, a home-screen widget,
local session history, and Health Connect as an optional data source.

- Flutter stable 3.47.x / Dart 3.13.x, Android only, `minSdk` 28.
- The previous native Android prototype is archived at Git tag
  `archive/android-prototype`; do not restore it unless the user asks.
- The Flutter app UI lives in `lib/`. The home-screen widget is native Kotlin/Glance
  under `android/app/src/main/kotlin/com/sleepy3/app/`.
- Platform features that cannot run in Flutter (the widget, Health Connect manifest
  entries, app labels and the custom sleep notification card) stay in the Android layer
  behind small, documented bridges.
- Current state: v0.4.3 is the latest stable release (without the home-screen widget). The
  single contextual Sleep/Wake action on Home, the live sleeping duration and its
  entrance cue, the sleep state machine, Drift persistence,
  Stats summary with tonal cards, a draggable advanced sheet with a 70 % snap (metrics,
  charts and insights), pull-to-refresh, goal marks and their animation, the session
  panel, manual session entry from the Stats FAB, session editing/deleting and
  read-only details for other apps' records, the bento Settings (tonal cards for the sleep
  goal, reminders, sleep data, appearance and Stats summary, plus the About card with the
  repository, update check and licenses), the `AMOLED` pure-black theme, the `Data`
  section that exports and imports the
  local history, the silent ongoing sleep-status
  notification with a live timer, goal time and Wake action, the reminder's Start sleep
  action, Health Connect (Local/Google Health, pending uploads, copy actions,
  full history access and per-build record ownership), the GitHub update check and its
  release dialog with the full release notes rendered in-app (sheen title, glowing target
  version and a manual check that reopens it), the glass dock, the Space Grotesk /
  Google Sans Flex type, the branded launcher icon and splash, and the manual release
  workflow (`minor`, `patch`, `exact`) work. The Glance widget is the next milestone
  (0.5.0). Sessions, preferences and Health Connect metadata live in `sleepy3.sqlite`
  (schema v6); generated Drift and localization code is committed.

## Commands

Run from the repository root:

```bash
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter run

dart format .
dart run build_runner build
dart run tool/generate_brand_assets.dart         # launcher icons and splash mark
dart run tool/apply_release_notes.dart vX.Y.Z   # curated notes for a stable release
```

Hot reload: run `flutter run` and press `r`; no Android Studio is required.

## Architecture

Target structure:

```text
lib/
├── main.dart
├── app/                 # MaterialApp, routing, dependency wiring
├── core/
│   ├── notifications/   # shared flutter_local_notifications plugin and tap routing
│   └── theme/           # Material 3 theme and design tokens
├── l10n/                # ARB files, generated AppLocalizations and helpers
└── features/
    ├── sleep_tracking/  # domain, data, application, presentation
    ├── stats/           # application and presentation
    ├── settings/        # bento home, subpages, theme, app version, about and preferences
    ├── health/          # sources, Health Connect gateway, sync, copy, history access
    ├── reminders/       # nightly local notification, scheduler and Settings card
    ├── backup/          # versioned history file, Android picker gateway and Data section
    ├── updates/         # GitHub release check, About card action and launch dialog
    └── widget/          # home_widget bridge and pending events
```

- UI imports: use `package:material_ui/material_ui.dart` and
  `package:material_3_expressive/material_3_expressive.dart`; do not import
  `package:flutter/material.dart` in app code.
- Type: Space Grotesk (`wght` 300–700 only) covers the M3 scale. The live clock uses it
  at 700 through `Sleepy3Theme.clock`; M3's emphasized `displayLarge` is 500, so the
  weight is a design decision. The home brand, the Stats/Settings page titles and the
  action control labels (Sleep, slide, saving and results) at `titleLarge` 22 sp use
  `GoogleSansFlexTitles`, an instanced Google Sans Flex with `wght` 900, `wdth` 112.5
  and `ROND` 35 baked in and only `opsz` live (28–32). Apply it through
  `Sleepy3Theme.brandTitle`; those axes are also a design decision outside M3
  (emphasized styles top out at 700). See `assets/fonts/README.md`.
- Brand assets live in `assets/brand/`. The launcher mipmaps, the adaptive icon XML, the
  Android 12+ `drawable*/launch_mark.png` sprites and `Sleepy3-mark.png` are generated with
  `dart run tool/generate_brand_assets.dart`; the splash itself is
  `lib/app/splash_gate.dart`. Keep the native launch colors in `values/colors.xml` and
  `values-night/colors.xml` equal to `Sleepy3Theme.lightBackground` and
  `Sleepy3Theme.darkBackground`.
- The native splash follows the app theme on Android 12+ through
  `UiModeManager.setApplicationNightMode`. `AppNightModeBridge` (Kotlin) and
  `AndroidAppNightMode` (Dart) keep it in sync at startup and whenever the theme changes;
  do not replace it with a system-only check. AMOLED maps to Android night mode; the
  native launch window still uses the dark brand body `#121318`, while `SplashGate`
  draws the scheme surface `#000000`. A native pure-black splash would need its own
  native flag or theme alias.
- `material_ui` is pinned to 1.7.0 because 1.8.0's `RoundedPolygon` conflicts with
  `material_new_shapes` used by `material_3_expressive` 1.1.7. Do not bump it until
  the packages are compatible. `material_new_shapes` 1.0.0 is also a direct dependency:
  it is the official M3 shape library used by the Settings card figures; keep its version
  aligned with the transitive one.
- State management: Riverpod.
- Local persistence: Drift over SQLite. The schema lives in
  `lib/features/sleep_tracking/data/sleepy3_database.dart` and the generated
  `.g.dart` file is committed. Bump `schemaVersion` and add a migration before
  changing an existing column. Settings use the same database through the
  `preferences` key/value table; do not add `shared_preferences`.
- Localization: all user-facing copy lives in `lib/l10n/app_en.arb` (template) and
  `lib/l10n/app_es.arb`. Generated files under `lib/l10n/generated/` are committed;
  regenerate with `flutter gen-l10n` (also runs on `flutter pub get`). UI code reads
  `context.l10n` from `lib/l10n/l10n.dart`. Do not hardcode user-facing strings,
  semantics labels, tooltips, snackbars or dialog copy in widgets. Dates and times use
  `l10n.localeName` with `intl`; durations and plurals use the ARB messages. The app
  language is stored in `preferences` under `language`; there is no visible `System`
  option: on first launch the device language is resolved and stored, matching the
  12/24-hour preference.
- Reminder: `lib/features/reminders/` owns the optional nightly local notification.
  `SleepReminderController` serializes permission, scheduling and cancellation;
  `Sleepy3App` syncs it on launch, resume, Sleep/Wake changes and language changes.
  A sleeping session pauses the reminder, waking re-arms it, and tapping the notification
  returns to Home. The notification also carries a **Start sleep** action that opens Home
  and applies the normal Sleep path; the notification layer never writes a session by
  itself. `flutter_local_notifications` is pinned to 22.3.3 (23 needs
  `compileSdk` 37); it uses `inexactAllowWhileIdle`, so do not add exact-alarm permissions
  without a product decision. The reminder preference lives in `preferences` as
  `sleep_reminder_enabled` and `sleep_reminder_time`; no schema migration is needed.
- Sleep status notification: while a session is open, `SleepingNotificationController`
  posts an ongoing, silent, low-importance notification (id 1002, channel `sleep_status`)
  with a big `RemoteViews` chronometer based on `startedAt` and a `Goal 8h · until …` line.
  `NativeSleepingNotificationPresenter` calls the Kotlin `SleepingNotificationBridge`; the
  shared `LocalNotifications` still owns permission and the reminder. The card includes a
  **Wake** action that opens Home and runs the same Wake flow as the large action; a normal
  session closes and an out-of-range one shows the short/long confirmation, so it is never
  discarded silently. A Wake tapped during a cold start is kept by the bridge until Dart
  calls `ready`, and Home waits for the splash before showing the dialog. Tapping the card
  body only opens Home. The native card falls back to the standard layout at large system
  font scales or if inflation fails, so do not remove that path. It is not a foreground
  service, so the chronometer keeps running when the app process dies. `Sleepy3App` syncs
  it on launch, resume, open-session changes, language changes and time-format changes.
  `SleepingNotificationEnabledController` owns the `Sleep in progress` switch in Settings;
  the preference is `sleep_status_notification_enabled`, missing means enabled. Turning it
  off cancels the card immediately; enabling it requests permission first and keeps the
  one-time prompt flag in `preferences` as `sleep_notification_permission_asked`, so do not
  prompt again. It is independent from the nightly reminder. After a phone reboot it
  reappears when the app opens.
- Updates: `lib/features/updates/` reads the latest stable release from
  `https://api.github.com/repos/Juankyyy/sleepy3/releases/latest` (public, no token) once
  after the splash and from the update action in the Settings About card. The action shows
  idle/checking/up to date/available/failure; when a release is available, `Download` is the
  primary full-width action and a `refresh` icon button on its left checks again without
  downloading. Manual checks keep `Checking…` for at least 1 s; the automatic launch check
  is not delayed. A manual check that finds a newer release opens the dialog again, even
  for a version that was snoozed or dismissed; those preferences only suppress the
  automatic prompt. `Download` opens the `.apk` asset; the GitHub icon opens
  `https://github.com/Juankyyy/sleepy3` and `Licenses` opens the Flutter license page. The
  visible version omits the build number; the license page keeps
  it for diagnostics. The
  launch dialog shows the installed and target versions (`v0.4.0 → v0.4.1`, the installed
  one at 80 % opacity), the release theme when it exists, a `View on GitHub` link, a
  header `X` that snoozes that version for 24 hours and a `Don't remind me again` action
  that dismisses that version only; a newer version prompts again. The title loops a slow,
  wide sheen (~2.2 s sweep every ~5 s; `primary` in dark, a light band in light) and the
  target version breathes a strong `primary` glow while the dialog is open; both are off
  with Remove animations. The `Novedades` body is a 20 dp rounded card inset 8 dp on
  `surfaceDim`, with a 1 dp `outlineVariant` frame and no dividers around it; it renders the
  full release notes in a scrollable region while the header and actions stay pinned, and
  the dialog is capped at 85 % of the screen height (a product decision; M3 has no
  basic-dialog max height). The small renderer covers the curated Markdown subset
  (headings, bold/italic,
  inline code, lists, quotes, code fences, rules and links) and opens links with
  `url_launcher`; a failed link shows `Couldn't open the link` inline. It uses no Markdown
  package because this Flutter 3.47 app runs on `material_ui`. The action row uses an
  `OverflowBar` with a filled `Download` and a low-emphasis text `Don't remind me again`:
  side by side on a phone, stacked to the trailing edge at 200% or 320 dp; the body frame
  uses `outlineVariant`. The prompt decisions live in `preferences` as
  `update_prompt_dismissed_version`, `update_prompt_snoozed_version` and
  `update_prompt_snoozed_until`; there is no global switch and no schema migration. The
  app opens `url_launcher` for the release page/APK and never installs an APK itself.
  Release builds need `android.permission.INTERNET` in the main manifest (debug has its
  own). The release notes are English, so the `Novedades` body is English even when the UI
  is Spanish; the full notes also stay on GitHub.
- History backup: `lib/features/backup/` owns the versioned JSON file
  (`format: sleepy3.sleep-history`, `version: 1`), the `file_picker` gateway and the
  `Data` section of the Settings `Sleep data` page. Export uses the visible list in `SleepTrackingController`
  (the same list Stats shows): Local rows keep their provenance and Google Health records
  are written as read-only copies with their UUID, client id and source. The open session
  is never included. Import previews new, duplicate and invalid entries, deduplicates by
  exact times, Health Connect UUID and `healthClientRecordId`, and only writes local rows
  after confirmation. Imported local rows are blocked from automatic uploads
  (`health_sync_blocked`) and only `Send local history` sends and clears them; imported
  downloaded copies keep `origin='healthConnect'`, `source_id` and their UUID and stay read-only. Import never
  calls Health Connect. Android auto-backup includes `app_flutter/sleepy3.sqlite` and its
  journal through `res/xml/backup_rules.xml` and `res/xml/data_extraction_rules.xml`.
- Sleep data source: `Local` (default) reads only Drift; `Google Health` reads all
  `SLEEP_SESSION` records from Health Connect. Never mix the two lists. The open
  session and every finished session are always written locally first as a safety copy.
  In Local, only rows owned by Sleepy3 can be edited or deleted; downloaded copies are
  read-only. In Google Health, records written by the running build are editable with or
  without a local copy. Records written by the other Sleepy3 build (release vs debug) are
  read-only: Health Connect only lets the package that wrote a record change it, even
  though both packages belong to Sleepy3. Other apps' records are read-only too. Every row
  opens the session; read-only sessions open a details view with locked fields and a card
  that names the source app or the other Sleepy3 build.
- Health Connect: keep the platform behind `HealthConnectGateway`. Uploads and edits use
  the stable `clientRecordId = sleepy3-<startedAtMillis>` with an increasing
  `clientRecordVersion`; only `origin='local'` rows are written. Editing a synced session
  updates the same record, never a duplicate. The native `HealthConnectBridge` reads the
  record's real client id and version first, so a row migrated from an older version cannot
  create a duplicate; records from other packages stay read-only. Deletes try the current
  UUID first, then the stored client id, then re-read by exact times; a record that no
  longer exists counts as deleted. The bridge returns `deleted`, `notFound`, `permission`
  or `failed` so the editor can explain the outcome. Downloads deduplicate by
  `healthRecordId` and exact start/end times, only update `origin='healthConnect'` rows,
  never delete or overwrite local rows and store the writer package in `source_id`.
  Without `READ_HEALTH_DATA_HISTORY`, reads stop at 30 days and the UI says so.
- Editing: `sleep_session_edit_service.dart` decides whether Health Connect or the local
  row goes first, validates the draft through `session_edit.dart` and returns an explicit
  result for the editor. In Google Health, a record without a local copy goes through
  `HealthConnectGateway.updateSleepSession`. The current package comes from
  `currentAppPackageProvider` (`PackageInfo.packageName`, overridden in `main`), not from
  the list of Sleepy3 packages. The editor lives in
  `lib/features/stats/presentation/widgets/session_editor.dart`; the tracking controller
  updates `closedSessions` in memory without reloading the history. Read-only sessions
  reuse the editor content with static fields, no Save/Delete and a `Read-only session`
  card above `Fell asleep`; `AppInfoBridge` resolves the source app label and falls back
  to `another app`. A delete that needs Google Health permission offers **Allow** and
  retries after the permission dialog.
- Retries: pending uploads are retried on launch/resume by `Sleepy3App`; copy actions are
  explicit and never change the selected source. In Local, automatic retries only update
  sessions that already have a Health Connect record and never upload new ones. In Google
  Health, all pending sessions are retried. WorkManager is reserved for future background
  work.
- Theme: `ThemeModeController` owns `System` / `Light` / `Dark` / `AMOLED`; `Sleepy3App`
  resolves the brightness with the fixed Sleepy3 schemes, and `AMOLED` pins the dark
  accent over a pure-black body. The palette is fixed: light body `#EFF4F9` with
  `#252B81` primary, dark body `#121318` with `#C6CCF7` primary, and AMOLED body
  `#000000` with containers stepped from `#0D0E13` to `#26272D` (a Sleepy3 extension;
  M3's dark body is tone 6, not black). Keep `M3EMaterialApp.autoTheming` disabled and
  do not add dynamic color. The Settings bento adds a fixed pastel extension (lavender,
  sky, mint, peach, rose and neutral) with light/dark pairs in `SettingsPalette`; it is
  scoped to Settings, is not dynamic color and its text/icon contrast is covered by a
  unit test.
- Settings: the home is a bento of tonal cards in
  `features/settings/presentation/widgets/bento/`. Each card's background figure is a
  different `MaterialShapes` shape (`BentoFigure`), and the `BentoBadge` uses the same
  `BentoFigureShape` as that card's figure; both are decorative (`IgnorePointer`,
  `ExcludeSemantics`, paths drawn with `CustomPainter`) and must not take taps or affect
  layout. `Sleep data` and `Appearance`
  open `SettingsPage` subpages; the reminder/status cards use the whole card as the switch
  target, with the switch as a visual state and the time chip as a separate action. The
  About card is the only home for version, repository, update check and licenses.
- App version: load `package_info_plus` before `runApp`; `appVersionProvider` is null
  when the platform cannot provide it, and the About card hides the version and the update
  button.
- Debug builds use `com.sleepy3.app.debug` (label `Sleepy3 Debug`, `-debug` version
  suffix) so they coexist with signed release APKs. Do not remove the suffix.
- The widget uses `home_widget` and native Jetpack Glance. Widget taps are written to
  a pending-events queue and reconciled by the Flutter app on launch/resume.
- Keep time-dependent logic testable by injecting a clock; never call
  `DateTime.now()` directly in domain logic that has tests.

## Material Design 3 / M3 Expressive

The M3 spec lives at `.agent-skills/m3-expressive/`. It is not auto-loaded: open it on
every task that touches UI, even a one-line change.

Before writing, reviewing or proposing any Material Design UI (components, dp values,
corner radii, motion springs, type styles, color roles, adaptive layouts, transitions),
do all three:

1. Read `.agent-skills/m3-expressive/SKILL.md` and follow its "Where to look" table into
   the specific reference file.
2. Read `references/visuals.md` and search `visuals/INDEX.tsv` **by caption, not by
   filename** for the component, pattern or layout at hand; open the resulting images
   (plain PNG/JPG files) before deciding composition, size or state styling.
3. Leave the trail: in the reply, name the reference files read and the image
   paths/captions used. A UI change without that trail is not finished.

Minimum images to open, by kind of work:

| Work | Images |
|---|---|
| using or restyling a component | anatomy + state grid in `visuals/components_<name>/` |
| any sizing/spacing decision | measurement spec in `components_*` or `styles_*` |
| new screen or layout change | `visuals/foundations_layout_canonical-examples/` or `foundations_layout_layout-overview/` |
| type scale or emphasis | `visuals/styles_typography/` |
| color role or contrast | `visuals/styles_color_roles/`, `styles_color_system/` |
| reviewing an existing design | do/don't pairs (`grep -i "don't" visuals/INDEX.tsv`) |

Never state a number, token name, or component name from memory. Look it up:
- exact values (type scale, radii, springs, elevation) -> `references/tokens.md`
- per-component dp geometry -> `references/component-tokens.md`
- component behavior, variants, do/don'ts -> `references/components/*.md`
- platform API availability -> `references/platforms.md`

If a value genuinely isn't in M3, say so and label it "my design decision (not in M3)"
rather than presenting it as spec.

## Convenciones

- **Idioma**: código, comentarios, mensajes de commit y notas de release en **inglés**.
  La UI está en **inglés y español**; todo el copy vive en `lib/l10n/app_en.arb` y
  `lib/l10n/app_es.arb`, nunca en los widgets.
- **Commits**: convencionales, en inglés, con scope (`feat(ui): …`, `fix(core): …`,
  `docs(spec): …`, `chore`, `ci`, `refactor`).

## Flujo de trabajo (acordado con el usuario)

Detalle completo en `SPEC.md §1`.

1. Todo el trabajo nuevo en la rama `dev`. Hacer push a `dev` **no publica nada**: las
   releases son manuales. `main` permanece estable y **solo se toca con autorización
   explícita del usuario**.
2. **Paso a paso**: espera a que el usuario pida módulos o cambios concretos; no generes la
   app entera de golpe. Al terminar, indica qué debe probar el usuario.
3. **Aviso previo**: no se hacen commits ni pushes sin avisar antes. Propón el mensaje y
   espera el OK. «Haz los commits» autoriza commit **y push a `dev`** a la vez, sin lanzar
   ninguna release: el trabajo nunca se queda solo en local.
4. **`main` y releases, solo a petición**: el merge o push a `main` se hace únicamente
   cuando el usuario lo pide, tras verificar el bloque/funcionalidad en su máquina. El
   agente nunca toca `main` por iniciativa propia, ni siquiera con «Haz los commits». Ese
   push **no publica nada**. La release se lanza después, solo cuando el usuario lo pide y
   elige la versión: `minor` (`v0.X.0`) o `patch` (`v0.X.Y`). Antes de ejecutar, el agente
   confirma el tag calculado y propone el `<Tema>` de las notas. Por defecto **toda release
   lleva tema**, también los patch; solo se omite si el usuario pide explícitamente «sin
   tema», y entonces el título es `vX.Y.Z` y las notas se organizan por cambios, sin
   sección temática. Espera el OK del tag y del tema/notas.
5. **Versiones y notas**: no se toca `pubspec.yaml`; el CI calcula versión y versionCode
   desde el tag más alto y crea el tag al publicar. Las releases se lanzan a mano desde
   `main` con `.github/workflows/release.yml` (`bump=minor` o `bump=patch`). Tras publicar,
   escribir `release-notes/vX.Y.Z.md` con la primera línea
   `<!-- title: vX.Y.Z - The <Tema> Update -->` (o `<!-- title: vX.Y.Z -->` sin tema) y
   ejecutar `dart run tool/apply_release_notes.dart vX.Y.Z`. La firma usa los secrets del
   repo; si faltan, el workflow falla.
6. **Documentación como parte del cambio**: actualiza SPEC.md si cambia el comportamiento o
   la arquitectura, y README.md si el cambio es visible para el usuario.
