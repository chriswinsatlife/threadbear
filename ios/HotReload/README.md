---
review_status: unreviewed
approval_status: pending
runtime_verification: pending
---

# Threadbear Hot Reload

The iOS development command builds a separate InjectionLite dynamic library and a Debug app with interposable symbols, per-file compiler commands, and the `HOT_RELOAD` compilation condition. The app has no InjectionLite package dependency. Outputs and logs stay in the repository's ignored `.local/hot_reload/ios` directory.

Run commands on the macOS execution host assigned to native development. Build and edit the same checkout on that host.

## Build

From the repository root:

```bash
bash ios/scripts/hot_reload.sh build ios
bash ios/scripts/hot_reload.sh environment ios
```

Each build creates a fresh result bundle and log directory, with separate app and injection-library DerivedData. Use the existing normal build workflow for delivery.

## Launch

For a fresh app process, the `environment` command clears the event and console logs, then prints JSON containing the application bundle, process environment, and process arguments. Install and launch the app with the device-control interface assigned to the execution host. Pass every printed environment entry and argument to the app process. The build activity-log argument must identify the exact app build on that host. The watched roots are the app and ThreadbearKit sources.

After launch:

```bash
bash ios/scripts/hot_reload.sh prime ios
```

The command waits for the watcher and creates, modifies, and removes a disposable non-Swift file to consume the initial event-stream restart. Prime each new app process before saving Swift edits.

## Reload

Record `written_after` immediately before saving a compiled Swift source on the execution host, save the edit, and run the waiter afterward:

```bash
written_after="$(bun -e 'console.log(Date.now() / 1000)')"
bash ios/scripts/hot_reload.sh wait ios "$written_after" ios/Threadbear/ThreadbearApp.swift
```

Supply several edited files as separate arguments. Avoid simultaneous changes to files with identical basenames. Set `HOT_RELOAD_TIMEOUT` to change the wait duration. The waiter exits zero after reload, one after compilation failure, and two after timeout or invalid arguments. A compilation event alone does not satisfy the waiter.

The event log records the process, source basename, timestamps, compilation status, and reload duration. The console log contains compiler diagnostics. Preserve both logs and the matching activity log throughout development.

Injection causes the iOS root to recreate its view subtree, preserving app-level models while allowing view-local state, navigation, and presentations to reset. SwiftUI body edits that change opaque return types require type erasure in the edited view or a rebuild; stored properties, signatures, generic structure, assets, and target or package changes require a rebuild.

Neither the archived SwiftUI macOS app nor BearDock has an integration. Active macOS desktop development uses GPUI through its existing workflow, and the notification extension requires separate process verification.

## Runtime Verification

Build, launch, reload, and screenshot verification remain pending. Establish a visible edit, unchanged process, reload event, deliberate compilation failure, restored source, and successful reload before relying on the mode. Run a separate normal build before delivery.
