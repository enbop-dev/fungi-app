---
name: fungi-app-daemon-compatibility
description: Verify Fungi Core integration when changing daemon RPC contracts, session lifecycle, device or service operations, or the bundled Core.
---

# Core compatibility

1. Establish the affected RPCs and behavior, the target channel and Core
   version. Read `FUNGI_VERSION`, the README, `lib/app/models/daemon_compatibility.dart`,
   and the relevant controller/client code. Compare with the official Core
   release and proto, not an assumed latest or nightly interface.
2. For stable verification, fetch the pinned artifact with
   `scripts/fetch_core_artifacts.sh --channel stable` (select the required
   platform/architecture when needed). Follow the README and
   `.github/workflows/tests.yml` for the SDK, protobuf tools, and gRPC
   generation. Do not hand-edit `lib/src/grpc/generated/`. Regenerate from
   matching artifacts and check for unexpected drift; if the interface changes
   intentionally, review the generated diff and verify regeneration is
   reproducible.
3. Use relevant tests in `test/`, including the daemon models,
   service-apply client, and service dialog where applicable. Preserve
   supported API-line checks and service semantics documented in the README.
   Cover relevant failure states: incompatible or lost daemon, permission or
   identity mismatch, stale results, partial Apply/start, connection or
   refresh failures.
4. For interaction changes, verify against real Core through the native app.
   Use a disposable OS user, VM or test device with isolated app and daemon
   state: desktop GUI starts the bundled Core without a config-directory
   override; Android has its own app data and foreground service. Never test
   mutations against existing personal services or daemon state. Check the
   bundled binary's build information (`fungi info build --json`). Use the
   same isolated daemon directory (`--fungi-dir` when required) to inspect the
   discovered RPC address (`fungi info rpc-address`) and confirm the live
   daemon version and identity (`fungi info version`, `fungi info id`). On
   platforms where the CLI cannot access app-private data, use an equivalent
   RPC observation and report any limitation. For remote behavior add disposable peers,
   including an unavailable peer when isolation or recovery is relevant.
   Verify actual access/endpoint and resulting service state, not just a
   successful RPC or displayed address.
5. Follow the test workflow for OS-specific prerequisites and use the GUI
   verification skill for the native interaction. Clean up only disposable
   processes and data.

Report the app revision and Core version/channel, relevant test topology,
reproduced outcomes, test results, and unverified platforms or cases.
Do not substitute mocks or preview data for real compatibility evidence;
report a blocker if real verification is unavailable.
