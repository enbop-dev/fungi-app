---
name: fungi-app-gui-verification
description: Develop and verify user-facing Flutter behavior in the native Fungi App GUI and, if present, its sample-data preview.
---

# GUI verification

1. Identify the changed user journey, target platform, expected behavior, and
   relevant failure states. Trace the actual entry point (`lib/main.dart`),
   UI under `lib/ui/`, and state in `lib/app/` before changing it.
2. Keep UI and interaction behavior shared. If the checkout includes a
   separate preview entry point, use the same production widgets and theme;
   confine simulated devices, operations, and preview controls to the preview
   boundary. Verify both affected paths. A preview is not a daemon integration
   test.
3. Add or update focused regressions under `test/`. Exercise relevant
   loading, empty, error, and recovery states, responsive layout (compact and
   desktop widths), input methods, and readable labels. Select scenarios that
   can expose a regression rather than testing every combination.
4. Use the SDK and dependencies specified in the README and test workflow.
   Run focused `flutter test <test-file>` during development; format changed
   Dart files, then run `flutter analyze` and `flutter test` after substantive
   changes. When the preview is present, use its documented run/build command.
5. For changed interactive workflows, run the real native app using the
   documented stable command or a platform distribution build with matching
   Core. Use disposable app and daemon state; see
   `fungi-app-daemon-compatibility` for daemon-dependent checks. Actually
   perform the affected workflow and inspect its result. For a purely visual
   change, inspect the rendered UI; build success alone does not establish
   usable layout or interaction.

Report the app revision, platform, observed workflow, automated check results,
and anything not exercised. Distinguish widget tests, preview simulation,
native build, and real native interaction. If a required platform or GUI is
unavailable, mark that verification blocked or outstanding. Keep transient
evidence outside the repository. Stop after the scoped behavior and
verification criteria are met.
