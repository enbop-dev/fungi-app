# Fungi App

The official graphical interface for managing devices and services on a [Fungi](https://github.com/enbop/fungi) network.

On macOS, we recommend installing Fungi App through our Homebrew tap:

```bash
brew tap enbop/fungi
brew install --cask fungi-app
```

For the nightly channel instead:

```bash
brew tap enbop/fungi
brew install --cask fungi-app-nightly
```

## Architecture

Fungi App communicates with the underlying `fungi` binary via **gRPC**. The app can start and stop an app-managed daemon, or connect to a compatible daemon that was already started by the user.

## Versioning

Fungi App currently tracks the `fungi` core release line directly.

- The app version should match the compatible core daemon version, for example `0.7.0`.
- UI-only repackaging or platform-specific release increments should use build metadata, for example `0.7.0+4`.

## Development

### Prerequisites

1.  **Flutter SDK**: Ensure you have the latest Flutter SDK installed.
2.  **Fungi Artifacts**: download the matching core binary and proto:
    ```bash
    scripts/fetch_core_artifacts.sh
    ```
    Use `--platform android` for Android, or `--platform all` to prepare every packaged target. Artifacts are placed under `fungi-artifacts/<channel>/<platform>/<arch>/`.
3.  **macOS**: If you're building on macOS, install CocoaPods (required for macOS Flutter plugins):
    ```bash
    brew install cocoapods
    pod setup
    ```

### Code Generation

If you modify the `.proto` definitions, regenerate the Dart gRPC code:

```bash
# Install protoc_plugin
dart pub global activate protoc_plugin 21.1.2

# Update path
export PATH="$PATH:$HOME/.pub-cache/bin"

# Regenerate gRPC code
protoc --dart_out=grpc:lib/src/grpc/generated -Ifungi-artifacts fungi-artifacts/fungi_daemon.proto
```

### Running the App

```bash
flutter pub get
flutter run
```

For Android development builds, select the nightly flavor:

```bash
flutter run --flavor nightly
```

### Distribution Build

```bash
scripts/build_macos_dist.sh
scripts/build_linux_dist.sh
scripts/build_windows_dist.sh
scripts/build_android_dist.sh
```

Stable builds must opt in explicitly:

```bash
scripts/build_macos_dist.sh --channel stable
```

### Interactive UI preview

Run `flutter run -t lib/main_preview.dart` on a configured Flutter device or
`flutter run -d chrome -t lib/main_preview.dart` in Chrome. The separate entry
point uses the app theme and an in-memory sample network. Use the scenario menu
in the toolbar to reset the network or explore offline and empty states. Search
for Grafana across devices, connect to PostgreSQL, or use **Apply service**
(**+** on phones) to review and apply a sample service. Changes last until the scenario changes or the preview
restarts.

**All services** pins favorites above the remaining services. Tap a row to
toggle its details. Use the round shortcut to act without opening the row.
The PostgreSQL shortcut simulates a connection and copies the sample address
to the system clipboard. In **Window** mode at 880 × 480 or larger, switch
between **Side panel** and **Inline** in the footer. **Phone** and narrow
windows expand one service at a time below its row.

In the web lab, compare **Unified** and **Bottom tabs** from the toolbar.
Exit full screen to show the toolbar. In Unified, add a sample device from the
sidebar or phone device picker. Choose **Discover via mDNS** to try the simulated
Office mini. Open **Device details** next to its name to rename or remove it.
**Settings → Trusted devices** manages trust separately. The experiment runs in
memory and does not change native app navigation or call a live daemon.

The native app and the preview both use **Unified** and **B Compact** by
default. The status opens local device details. At narrow sizes, tap the status
to see the hostname. The desktop window manager owns the app title and icon.
Only phone mode shows a small logo next to the view picker. Compare window
content at the same logical size, excluding the title bar and preview controls.

The shared interface lives in `lib/ui/widgets/`.

- `home_shell.dart` composes navigation, the Settings menu and the directory.
- `workspace_session.dart` renders status, local details and reconnect controls.
- `service_directory.dart` renders the tree, search, filters, list and details.
- `directory_device_controls.dart` contains the device and trust panels.

The native `DashboardPage` and `DaemonSession` supply controller snapshots and
actions. `PreviewWorkspace` and `PreviewSession` supply in-memory equivalents.
The lab owns its simulated window chrome and A/C comparison selectors. Use
`lib/main.dart` to verify the live daemon controls, full Settings and Advanced
pages, service creation and system integration. The preview uses example data
and simulated actions for these workflows.
