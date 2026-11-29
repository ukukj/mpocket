#!/bin/bash
set -euo pipefail

readonly TEAM_ID="6PC377322H"
readonly BUNDLE_ID="kr.mpocket.ledger"
readonly LABEL="kr.mpocket.auto-reinstall"
readonly BRANCH="main"
readonly DAY=86400
readonly REFRESH_WHEN_DAYS_LEFT=4
readonly NOTIFY_WHEN_DAYS_LEFT=2
readonly MIN_NEW_DAYS=6
readonly TEST_TIME_LIMIT_SECONDS=600

REPO_DIR="${MPOCKET_REPO:-$(cd "$(dirname "$0")/.." && pwd)}"
readonly REPO_DIR
readonly STATE_DIR="$HOME/Library/Application Support/$LABEL"
readonly SRC_DIR="$STATE_DIR/src"
readonly DERIVED_DIR="$STATE_DIR/DerivedData"
readonly TEST_BUILD_DIR="$STATE_DIR/CoreTestBuild"
readonly APP="$DERIVED_DIR/Build/Products/Debug-iphoneos/MPocket.app"
readonly AGENT_SCRIPT="$STATE_DIR/auto-reinstall.sh"
readonly LOG_FILE="$HOME/Library/Logs/$LABEL.log"
readonly PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
readonly PROFILES_DIR="$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"

days_left=""

log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') $*"
}

fail() {
    log "실패: $*"
    if [ -n "$days_left" ] && [ "$days_left" -lt "$NOTIFY_WHEN_DAYS_LEFT" ]; then
        osascript -e "display notification \"$* (로그: $LOG_FILE)\" with title \"메포켓 자동 재설치 실패\"" || true
    fi
    exit 1
}

run_with_time_limit() {
    /usr/bin/perl -e 'alarm shift; exec @ARGV' "$@"
}

stop_leftover_tests() {
    pkill -f -- "$TEST_BUILD_DIR/" || true
}

profile_value() {
    security cms -D -i "$1" 2>/dev/null | plutil -extract "$2" raw -o - -
}

iso_to_epoch() {
    date -j -u -f "%Y-%m-%dT%H:%M:%SZ" "$1" +%s
}

epoch_text() {
    date -r "$1" '+%m/%d %H:%M'
}

detect_device() {
    local json count index udid
    json="$(mktemp)"
    xcrun devicectl list devices --json-output "$json" >/dev/null 2>&1 || { rm -f "$json"; return 1; }
    count="$(plutil -extract result.devices raw -o - "$json")"
    udid=""
    for ((index = 0; index < count; index++)); do
        if [ "$(plutil -extract "result.devices.$index.hardwareProperties.deviceType" raw -o - "$json")" = "iPhone" ] \
            && [ "$(plutil -extract "result.devices.$index.connectionProperties.pairingState" raw -o - "$json")" = "paired" ]; then
            if [ -n "$udid" ]; then
                rm -f "$json"
                echo "페어링된 아이폰이 둘 이상이라 고를 수 없음" >&2
                return 1
            fi
            udid="$(plutil -extract "result.devices.$index.hardwareProperties.udid" raw -o - "$json")"
        fi
    done
    rm -f "$json"
    [ -n "$udid" ] && echo "$udid"
}

installed_app_version() {
    local json version
    json="$(mktemp)"
    xcrun devicectl --timeout 30 device info apps --device "$1" --bundle-id "$BUNDLE_ID" --json-output "$json" \
        >/dev/null 2>&1 || { rm -f "$json"; return 1; }
    version="$(plutil -extract result.apps.0.bundleVersion raw -o - "$json" 2>/dev/null)" || version="none"
    rm -f "$json"
    echo "$version"
}

remove_cached_profiles() {
    local profile
    for profile in "$PROFILES_DIR"/*.mobileprovision; do
        [ -e "$profile" ] || continue
        if [ "$(profile_value "$profile" Entitlements.application-identifier)" = "$TEAM_ID.$BUNDLE_ID" ]; then
            rm -f "$profile"
            log "맥에 남은 이전 프로파일 삭제: $(basename "$profile")"
        fi
    done
}

refresh() {
    local mode="$1"
    mkdir -p "$STATE_DIR"
    shlock -f "$STATE_DIR/lock" -p $$ || { log "이미 실행 중이라 건너뜀"; exit 0; }
    trap 'rm -f "$STATE_DIR/lock"' EXIT

    local now installed_expiry udid current_version recorded_version build_version commit app_id expiry_iso new_expiry
    now="$(date +%s)"
    installed_expiry="$(cat "$STATE_DIR/installed-expiry" 2>/dev/null || echo 0)"
    days_left=$(((installed_expiry - now) / DAY))
    if [ "$mode" = "scheduled" ] && [ "$installed_expiry" -gt "$((now + REFRESH_WHEN_DAYS_LEFT * DAY))" ]; then
        log "아직 이름: 마지막 자동 설치 만료 $(epoch_text "$installed_expiry")"
        exit 0
    fi

    udid="$(cat "$STATE_DIR/device" 2>/dev/null)" || fail "기기 정보 없음, 'scripts/auto-reinstall.sh install' 을 먼저 실행"
    current_version="$(installed_app_version "$udid")" || fail "폰에 연결 못 함 (같은 와이파이인지, 폰이 켜져 있는지 확인)"
    recorded_version="$(cat "$STATE_DIR/installed-version" 2>/dev/null || true)"
    if [ "$mode" = "scheduled" ] && [ "$current_version" != "${recorded_version:-none}" ]; then
        fail "폰의 빌드(버전 $current_version)가 마지막 자동 설치본이 아니라 덮지 않음 ($BRANCH 커밋으로 덮어도 되면 'scripts/auto-reinstall.sh reinstall')"
    fi

    git -C "$REPO_DIR" rev-parse --verify --quiet "$BRANCH^{commit}" >/dev/null || fail "$REPO_DIR 의 $BRANCH 에 커밋이 없음"
    commit="$(git -C "$REPO_DIR" rev-parse --short "$BRANCH")"
    rm -rf "$SRC_DIR" "$TEST_BUILD_DIR"
    mkdir -p "$SRC_DIR"
    git -C "$REPO_DIR" archive "$BRANCH" | tar -x -C "$SRC_DIR" || fail "$BRANCH 소스를 꺼내지 못함"
    if ! run_with_time_limit "$TEST_TIME_LIMIT_SECONDS" \
        swift test --package-path "$SRC_DIR/MPocketCore" --scratch-path "$TEST_BUILD_DIR" \
        >"$STATE_DIR/test.log" 2>&1; then
        stop_leftover_tests
        fail "MPocketCore 테스트 실패 또는 ${TEST_TIME_LIMIT_SECONDS}초 초과 ($STATE_DIR/test.log)"
    fi
    (cd "$SRC_DIR" && xcodegen generate --quiet) || fail "xcodegen generate 실패"
    build_version="1.$now"
    /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $build_version" "$SRC_DIR/Support/Info.plist" \
        || fail "빌드 버전을 넣지 못함"

    remove_cached_profiles
    xcodebuild -project "$SRC_DIR/MPocket.xcodeproj" -scheme MPocket -configuration Debug \
        -destination "id=$udid" -derivedDataPath "$DERIVED_DIR" -allowProvisioningUpdates build \
        >"$STATE_DIR/build.log" 2>&1 || fail "빌드 실패 ($STATE_DIR/build.log)"

    [ "$(/usr/libexec/PlistBuddy -c "Print :CFBundleVersion" "$APP/Info.plist" 2>/dev/null)" = "$build_version" ] \
        || fail "빌드된 앱의 버전이 $build_version 이 아님"
    app_id="$(profile_value "$APP/embedded.mobileprovision" Entitlements.application-identifier)" || app_id=""
    [ "$app_id" = "$TEAM_ID.$BUNDLE_ID" ] || fail "서명 팀·번들 ID 가 다름 ($app_id), 설치하면 기존 앱을 지워야 해서 멈춤"
    expiry_iso="$(profile_value "$APP/embedded.mobileprovision" ExpirationDate)" || expiry_iso=""
    new_expiry="$(iso_to_epoch "$expiry_iso" 2>/dev/null)" || new_expiry=0
    [ "$new_expiry" -gt "$((now + MIN_NEW_DAYS * DAY))" ] \
        || fail "새 서명 만료가 늘지 않음 ($(epoch_text "$new_expiry")), 설치 안 함"

    xcrun devicectl device install app --device "$udid" "$APP" >"$STATE_DIR/install.log" 2>&1 \
        || fail "설치 실패 ($STATE_DIR/install.log)"
    echo "$new_expiry" >"$STATE_DIR/installed-expiry"
    if [ "$(installed_app_version "$udid" || true)" = "$build_version" ]; then
        echo "$build_version" >"$STATE_DIR/installed-version"
    else
        log "설치 뒤 폰의 버전이 $build_version 으로 확인되지 않음, 다음 자동 실행은 멈추니 'reinstall' 을 한 번 더 실행"
    fi
    log "설치 완료: $BRANCH $commit, 폰 설치 만료 $(epoch_text "$new_expiry")"
}

install_agent() {
    local udid
    mkdir -p "$STATE_DIR" "$(dirname "$PLIST")" "$(dirname "$LOG_FILE")"
    udid="$(detect_device)" || { echo "페어링된 아이폰을 찾지 못함" >&2; exit 1; }
    echo "$udid" >"$STATE_DIR/device"
    cp "$0" "$AGENT_SCRIPT"
    cat >"$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$LABEL</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>$AGENT_SCRIPT</string>
        <string>run</string>
    </array>
    <key>EnvironmentVariables</key>
    <dict>
        <key>MPOCKET_REPO</key>
        <string>$REPO_DIR</string>
    </dict>
    <key>StartCalendarInterval</key>
    <array>
        <dict><key>Hour</key><integer>0</integer><key>Minute</key><integer>0</integer></dict>
        <dict><key>Hour</key><integer>6</integer><key>Minute</key><integer>0</integer></dict>
        <dict><key>Hour</key><integer>12</integer><key>Minute</key><integer>0</integer></dict>
        <dict><key>Hour</key><integer>18</integer><key>Minute</key><integer>0</integer></dict>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>StandardOutPath</key>
    <string>$LOG_FILE</string>
    <key>StandardErrorPath</key>
    <string>$LOG_FILE</string>
</dict>
</plist>
EOF
    plutil -lint "$PLIST" >/dev/null
    launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
    launchctl bootstrap "gui/$(id -u)" "$PLIST"
    echo "등록 완료: 기기 $udid, 저장소 $REPO_DIR, 0·6·12·18시마다 확인(잠자기였으면 깨어날 때), 로그 $LOG_FILE"
}

uninstall_agent() {
    launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
    rm -f "$PLIST" "$AGENT_SCRIPT"
    rm -rf "$SRC_DIR" "$DERIVED_DIR" "$TEST_BUILD_DIR"
    echo "해제 완료 (기기·설치 기록은 $STATE_DIR 에, 로그는 $LOG_FILE 에 남김)"
}

case "${1:-}" in
    run) refresh scheduled ;;
    reinstall) refresh forced ;;
    install) install_agent ;;
    uninstall) uninstall_agent ;;
    *)
        echo "사용법: $0 install | uninstall | reinstall | run" >&2
        exit 64
        ;;
esac
