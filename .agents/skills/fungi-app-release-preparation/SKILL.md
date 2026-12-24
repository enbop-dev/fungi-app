---
name: fungi-app-release-preparation
description: Prepare Fungi App release metadata and verify native distribution artifacts without publishing.
---

# Release preparation

1. Confirm the requested app version/build, bundled Core version and channel,
   and target platforms. Compare against the previous official release and
   the proposed diff.
2. Keep `FUNGI_VERSION`, `pubspec.yaml` (version/build),
   the app's fallback version in `lib/app/controllers/fungi_controller.dart`,
   supported daemon API line, README and CHANGELOG consistent with the intended
   release. Check Core compatibility and regenerate gRPC files when needed
   using `fungi-app-daemon-compatibility`.
3. Follow current README and `.github/workflows/tests.yml`,
   `.github/workflows/release.yml`, and
   `.github/workflows/android-release.yml` for platform tooling,
   supported artifacts, flavors and packaging. Both artifact download and
   distribution scripts default to nightly; explicitly select the intended
   channel. For example, a stable Linux build uses:
   ```sh
   scripts/fetch_core_artifacts.sh --channel stable
   scripts/build_linux_dist.sh --channel stable
   ```
   Use the corresponding existing build script and matching artifact for
   macOS, Windows, or Android. Run the applicable local verification and
   inspect the actual bundle for the correct Core, platform/architecture,
   app version and channel. Launch the packaged app where supported and
   check its displayed metadata and daemon connection.
4. Compare the proposed release with the actual verification evidence:
   record app revision, app/Core versions, channel, built artifact targets,
   checks and missing platform validation. Do not describe unavailable or
   untested builds as verified.

Preparation is local and does not authorize publication. The release workflows
publish artifacts; manual dispatch selects nightly, and stable tag pushes
can also update the Homebrew tap. Do not create/push tags, dispatch those
workflows, upload releases, modify signing secrets, or update downstream taps
as part of preparation. Report readiness and blockers separately from any
authorized publication.
