#!/bin/bash
set -euo pipefail

script_directory="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
app_directory="$(cd "$script_directory/.." && pwd)"
repository_directory="$(cd "$app_directory/.." && pwd)"
operation="${1:-help}"
platform="${2:-ios}"
case "$platform" in
  ios) destination='generic/platform=iOS Simulator'; products=Debug-iphonesimulator; scheme=Threadbear ;;
  macos) echo 'The archived SwiftUI macOS app has no hot-reload integration; desktop uses GPUI.' >&2; exit 2 ;;
  *) echo 'Platform must be ios or macos.' >&2; exit 2 ;;
esac
session_directory="$repository_directory/.local/hot_reload/$platform"
derived_data="$session_directory/application_derived_data"
library_derived_data="$session_directory/library_derived_data"
library_package="$app_directory/HotReload"
library_name=ThreadbearHotReload
library_binary="$library_derived_data/Build/Products/$products/PackageFrameworks/$library_name.framework/$library_name"
application_bundle="$derived_data/Build/Products/$products/Threadbear.app"
source_directories="$app_directory/Threadbear,$app_directory/ThreadbearKit/Sources"
event_log="$session_directory/events.jsonl"
console_log="$session_directory/application_console.log"

case "$operation" in
  build)
    mkdir -p "$session_directory"
    result_directory="$(mktemp -d "$session_directory/build.XXXXXX")"
    trap 'printf "Build logs: %s\n" "$result_directory" >&2' ERR
    (cd "$library_package" && xcodebuild -scheme "$library_name" -configuration Debug \
      -destination "$destination" ARCHS="$(uname -m)" \
      -derivedDataPath "$library_derived_data" CODE_SIGNING_ALLOWED=NO build) \
      > "$result_directory/library_build.log" 2>&1
    test -f "$library_binary"
    xcodebuild -project "$app_directory/Threadbear.xcodeproj" -scheme "$scheme" \
      -configuration Debug -destination "$destination" ARCHS="$(uname -m)" \
      -derivedDataPath "$derived_data" -resultBundlePath "$result_directory/application.xcresult" \
      'OTHER_LDFLAGS=$(inherited) -Xlinker -interposable' \
      'OTHER_SWIFT_FLAGS=$(inherited) -Xfrontend -enable-implicit-dynamic' \
      'SWIFT_ACTIVE_COMPILATION_CONDITIONS=$(inherited) DEBUG HOT_RELOAD' \
      EMIT_FRONTEND_COMMAND_LINES=YES COMPILATION_CACHE_ENABLE_CACHING=NO \
      SWIFT_COMPILATION_MODE=singlefile ENABLE_DEBUG_DYLIB=NO \
      CODE_SIGNING_ALLOWED=NO CODE_SIGN_ENTITLEMENTS= \
      ENABLE_APP_SANDBOX=NO ENABLE_HARDENED_RUNTIME=NO build \
      > "$result_directory/application_build.log" 2>&1
    printf 'Build logs: %s\n' "$result_directory"
    ;;
  environment)
    test -f "$library_binary"
    test -d "$application_bundle"
    build_log="$(ls -t "$derived_data"/Logs/Build/*.xcactivitylog | head -1)"
    mkdir -p "$session_directory"
    : > "$event_log"
    : > "$console_log"
    info_plist="$application_bundle/Info.plist"
    if [ "$platform" = macos ]; then info_plist="$application_bundle/Contents/Info.plist"; fi
    bundle_identifier="$(/usr/libexec/PlistBuddy -c Print:CFBundleIdentifier "$info_plist")"
    ruby -rjson -e '
      library, sources, events, console, log, app, identifier = ARGV
      puts JSON.pretty_generate({applicationBundle: app, bundleIdentifier: identifier, environment: {
        DYLD_INSERT_LIBRARIES: library, INJECTION_DIRECTORIES: sources,
        APPLE_HOT_RELOAD_EVENT_LOG: events, APPLE_HOT_RELOAD_CONSOLE_LOG: console
      }, arguments: ["-HotReloadingBuildLogsDir", log]})
    ' "$library_binary" "$source_directories" "$event_log" "$console_log" "$build_log" "$application_bundle" "$bundle_identifier"
    ;;
  prime)
    deadline=$((SECONDS + 60))
    until rg -q 'Watching for source changes' "$console_log"; do
      [ "$SECONDS" -lt "$deadline" ] || { echo "Watcher did not start; inspect $console_log" >&2; exit 1; }
      sleep 1
    done
    warmup_file="$(mktemp "$app_directory/Threadbear/hot_reload_warmup.XXXXXX")"
    trap 'rm -f "$warmup_file"' EXIT
    date +%s > "$warmup_file"
    sleep 2
    rm -f "$warmup_file"
    ;;
  wait)
    [ "$#" -ge 4 ] || { echo 'Usage: hot_reload.sh wait PLATFORM WRITTEN_AFTER FILE...' >&2; exit 2; }
    written_after="$3"
    shift 3
    wait_arguments=()
    for file in "$@"; do wait_arguments+=(--file "$file"); done
    exec bun "$script_directory/wait_for_hot_reload.ts" --event-log "$event_log" \
      --console-log "$console_log" --written-after "$written_after" \
      --timeout "${HOT_RELOAD_TIMEOUT:-60}" "${wait_arguments[@]}"
    ;;
  help|--help|-h)
    echo 'Usage: hot_reload.sh build|environment|prime [ios]'
    echo '       hot_reload.sh wait PLATFORM WRITTEN_AFTER FILE...'
    ;;
  *) echo 'Unknown operation; use --help.' >&2; exit 2 ;;
esac
