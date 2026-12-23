#!/bin/bash

set -Eeuo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

WORKDIR="$HOME/Desktop/IPA_DEB_Work"

echo "======================================"
echo "      IPA -> DEB Builder (tvOS/JB)"
echo "======================================"
echo ""
echo "Select language / Выберите язык:"
echo "1) Русский"
echo "2) English"
echo ""

read -r -p "Language [1/2]: " LANG_CHOICE
case "$LANG_CHOICE" in
    2) LANG="en" ;;
    *) LANG="ru" ;;
esac

msg() {
    case "$LANG:$1" in
        ru:tools) echo "Проверка необходимых утилит..." ;;
        en:tools) echo "Checking required utilities..." ;;

        ru:missing) echo "Ошибка: не найдена утилита" ;;
        en:missing) echo "Error: utility not found" ;;

        ru:ipa) echo "Путь к IPA: " ;;
        en:ipa) echo "IPA path: " ;;

        ru:notfound) echo "Файл не найден: " ;;
        en:notfound) echo "File not found: " ;;

        ru:unpack) echo "Распаковка IPA..." ;;
        en:unpack) echo "Extracting IPA..." ;;

        ru:noapp) echo "Приложение .app не найдено." ;;
        en:noapp) echo "No .app application found." ;;

        ru:detected) echo "Обнаружено приложение:" ;;
        en:detected) echo "Application detected:" ;;

        ru:name) echo "Название" ;;
        en:name) echo "Name" ;;

        ru:bundle) echo "Bundle ID" ;;
        en:bundle) echo "Bundle ID" ;;

        ru:version) echo "Версия" ;;
        en:version) echo "Version" ;;

        ru:inputname) echo "Введите название" ;;
        en:inputname) echo "Enter application name" ;;

        ru:inputbundle) echo "Введите Package / Bundle ID" ;;
        en:inputbundle) echo "Enter Package / Bundle ID" ;;

        ru:syncbundle) echo "Обновить CFBundleIdentifier в Info.plist под новый ID? [Y/n]: " ;;
        en:syncbundle) echo "Update CFBundleIdentifier in Info.plist to match new ID? [Y/n]: " ;;

        ru:inputversion) echo "Введите версию" ;;
        en:inputversion) echo "Enter version" ;;

        ru:inputarch) echo "Введите архитектуру" ;;
        en:inputarch) echo "Enter architecture" ;;

        ru:inputmaintainer) echo "Введите Maintainer" ;;
        en:inputmaintainer) echo "Enter Maintainer" ;;

        ru:provprompt) echo "Путь к .mobileprovision (Enter — пропустить): " ;;
        en:provprompt) echo "Path to .mobileprovision (Enter to skip): " ;;

        ru:provadded) echo "Профиль вложен как embedded.mobileprovision." ;;
        en:provadded) echo "Profile embedded as embedded.mobileprovision." ;;

        ru:signmode) echo "Способ подписи [1 - ldid (jailbreak/rootless), 2 - codesign (Apple Development)]: " ;;
        en:signmode) echo "Signing method [1 - ldid (jailbreak/rootless), 2 - codesign (Apple Development)]: " ;;

        ru:certprompt) echo "Имя сертификата codesign (Enter — выбрать первый доступный): " ;;
        en:certprompt) echo "codesign identity name (Enter for first available): " ;;

        ru:nocert) echo "Не найден действительный сертификат codesign." ;;
        en:nocert) echo "No valid codesign identity found." ;;

        ru:signature) echo "Извлечение entitlements и проверка подписи..." ;;
        en:signature) echo "Extracting entitlements and checking signature..." ;;

        ru:entok) echo "Entitlements подготовлены." ;;
        en:entok) echo "Entitlements prepared." ;;

        ru:entfail) echo "Не удалось извлечь оригинальные entitlements." ;;
        en:entfail) echo "Could not extract original entitlements." ;;

        ru:keychain) echo "Keychain Access Groups:" ;;
        en:keychain) echo "Keychain Access Groups:" ;;

        ru:continue) echo "Продолжить без оригинальных entitlements? [y/N]: " ;;
        en:continue) echo "Continue without original entitlements? [y/N]: " ;;

        ru:skip) echo "Продолжаем без оригинальных entitlements." ;;
        en:skip) echo "Continuing without original entitlements." ;;

        ru:cancel) echo "Сборка отменена." ;;
        en:cancel) echo "Build cancelled." ;;

        ru:sign) echo "Переподпись бинарников, библиотек и бандла..." ;;
        en:sign) echo "Resigning binaries, libraries, and bundle..." ;;

        ru:perms) echo "Настройка прав доступа (0755 для исполняемых файлов)..." ;;
        en:perms) echo "Setting file permissions (0755 for executables)..." ;;

        ru:structure) echo "Создание структуры DEB и скриптов uicache..." ;;
        en:structure) echo "Creating DEB structure and uicache scripts..." ;;

        ru:control) echo "Создание control..." ;;
        en:control) echo "Creating control..." ;;

        ru:cleanup) echo "Очистка лишних файлов (.DS_Store, ._* и т.д.)..." ;;
        en:cleanup) echo "Cleaning unwanted files (.DS_Store, ._* etc.)..." ;;

        ru:build) echo "Сборка DEB..." ;;
        en:build) echo "Building DEB..." ;;

        ru:cleanupdone) echo "Временные файлы удалены." ;;
        en:cleanupdone) echo "Temporary files removed." ;;

        ru:done) echo "СБОРКА ЗАВЕРШЕНА!" ;;
        en:done) echo "BUILD COMPLETED!" ;;

        ru:app) echo "Приложение" ;;
        en:app) echo "Application" ;;

        ru:deb) echo "DEB файл" ;;
        en:deb) echo "DEB file" ;;
    esac
}

expand_path() {
    local p="$1"
    p="${p/#\~/$HOME}"
    p="${p//\"/}"
    echo "$p"
}

echo ""
echo "$(msg tools)"
for CMD in unzip dpkg-deb ldid plutil codesign security; do
    if ! command -v "$CMD" >/dev/null 2>&1; then
        echo -e "${RED}$(msg missing): $CMD${NC}"
        exit 1
    fi
done

echo ""
read -r -p "$(msg ipa)" IPA_PATH
IPA_PATH=$(expand_path "$IPA_PATH")
if [ ! -f "$IPA_PATH" ]; then
    echo -e "${RED}$(msg notfound)$IPA_PATH${NC}"
    exit 1
fi

mkdir -p "$WORKDIR"
find "$WORKDIR" -mindepth 1 -maxdepth 1 -exec rm -rf {} +
cd "$WORKDIR"

echo ""
echo -e "${YELLOW}[1/7] $(msg unpack)${NC}"
unzip -q "$IPA_PATH"

APP_PATH=$(find Payload -maxdepth 1 -type d -name "*.app" | head -n 1)
if [ -z "$APP_PATH" ]; then
    echo -e "${RED}$(msg noapp)${NC}"
    exit 1
fi

INFO="$APP_PATH/Info.plist"
APP_NAME=$(/usr/libexec/PlistBuddy -c "Print :CFBundleDisplayName" "$INFO" 2>/dev/null || \
           /usr/libexec/PlistBuddy -c "Print :CFBundleName" "$INFO" 2>/dev/null || \
           basename "$APP_PATH" .app)
BUNDLE_ID=$(/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$INFO")
VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$INFO" 2>/dev/null || echo "1.0")
EXEC_NAME=$(/usr/libexec/PlistBuddy -c "Print :CFBundleExecutable" "$INFO")
EXECUTABLE="$APP_PATH/$EXEC_NAME"

if [ ! -f "$EXECUTABLE" ]; then
    echo -e "${RED}Executable not found: $EXECUTABLE${NC}"
    exit 1
fi

echo ""
echo "$(msg detected)"
echo "$(msg name): $APP_NAME"
echo "$(msg bundle): $BUNDLE_ID"
echo "$(msg version): $VERSION"

echo ""
read -r -p "$(msg inputname) [$APP_NAME]: " INPUT
APP_NAME=${INPUT:-$APP_NAME}

read -r -p "$(msg inputbundle) [$BUNDLE_ID]: " INPUT
PACKAGE_ID=${INPUT:-$BUNDLE_ID}

SYNC_BUNDLE=false
if [ "$PACKAGE_ID" != "$BUNDLE_ID" ]; then
    read -r -p "$(msg syncbundle)" SYNC_ANS
    case "$SYNC_ANS" in
        n|N|no|NO|нет|НЕТ) SYNC_BUNDLE=false ;;
        *) SYNC_BUNDLE=true ;;
    esac
fi

read -r -p "$(msg inputversion) [$VERSION]: " INPUT
VERSION=${INPUT:-$VERSION}

read -r -p "$(msg inputarch) [appletvos-arm64]: " INPUT
ARCH=${INPUT:-appletvos-arm64}

read -r -p "$(msg inputmaintainer) [Unknown]: " INPUT
MAINTAINER=${INPUT:-Unknown}

echo ""
read -r -p "$(msg provprompt)" PROV_PATH
PROV_PATH=$(expand_path "$PROV_PATH")

TEAM_ID=""
if [ -n "$PROV_PATH" ]; then
    if [ ! -f "$PROV_PATH" ]; then
        echo -e "${RED}$(msg notfound)$PROV_PATH${NC}"
        exit 1
    fi
    cp "$PROV_PATH" "$APP_PATH/embedded.mobileprovision"
    TEAM_ID=$(security cms -D -i "$APP_PATH/embedded.mobileprovision" 2>/dev/null | \
              plutil -extract TeamIdentifier.0 raw -o - - 2>/dev/null || true)
    echo -e "${GREEN}$(msg provadded)${NC}"
fi

if [ "$SYNC_BUNDLE" = true ]; then
    /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $PACKAGE_ID" "$INFO"
fi

echo ""
read -r -p "$(msg signmode)" SIGN_MODE
SIGN_MODE=${SIGN_MODE:-1}

CERT_NAME=""
if [ "$SIGN_MODE" = "2" ]; then
    read -r -p "$(msg certprompt)" CERT_INPUT
    if [ -n "$CERT_INPUT" ]; then
        CERT_NAME="$CERT_INPUT"
    else
        CERT_NAME=$(security find-identity -v -p codesigning 2>/dev/null | \
                    awk -F'"' '/"/{print $2; exit}')
    fi
    if [ -z "$CERT_NAME" ]; then
        echo -e "${RED}$(msg nocert)${NC}"
        exit 1
    fi
    if [ -z "$TEAM_ID" ] && [[ "$CERT_NAME" =~ \(([A-Z0-9]{10})\) ]]; then
        TEAM_ID="${BASH_REMATCH[1]}"
    fi
fi

echo ""
echo -e "${YELLOW}[2/7] $(msg signature)${NC}"
ENTITLEMENTS="$WORKDIR/entitlements.plist"
ENTITLEMENTS_FOUND=false

if [ -f "$APP_PATH/embedded.mobileprovision" ]; then
    if security cms -D -i "$APP_PATH/embedded.mobileprovision" 2>/dev/null | \
       plutil -extract Entitlements xml1 -o "$ENTITLEMENTS" - 2>/dev/null && \
       [ -s "$ENTITLEMENTS" ]; then
        ENTITLEMENTS_FOUND=true
    fi
fi

if [ "$ENTITLEMENTS_FOUND" = false ]; then
    if ldid -e "$EXECUTABLE" > "$ENTITLEMENTS" 2>/dev/null &&
       [ -s "$ENTITLEMENTS" ] &&
       plutil -lint "$ENTITLEMENTS" >/dev/null 2>&1; then
        plutil -convert xml1 "$ENTITLEMENTS"
        ENTITLEMENTS_FOUND=true
    elif codesign -d --entitlements :- "$APP_PATH" > "$ENTITLEMENTS" 2>/dev/null &&
         [ -s "$ENTITLEMENTS" ] &&
         plutil -lint "$ENTITLEMENTS" >/dev/null 2>&1; then
        plutil -convert xml1 "$ENTITLEMENTS"
        ENTITLEMENTS_FOUND=true
    else
        rm -f "$ENTITLEMENTS"
    fi
fi

if [ "$ENTITLEMENTS_FOUND" = true ]; then
    TARGET_ID="$PACKAGE_ID"
    if [ -n "$TEAM_ID" ]; then
        /usr/libexec/PlistBuddy -c "Set :com.apple.developer.team-identifier $TEAM_ID" "$ENTITLEMENTS" 2>/dev/null || \
        /usr/libexec/PlistBuddy -c "Add :com.apple.developer.team-identifier string $TEAM_ID" "$ENTITLEMENTS" 2>/dev/null || true

        /usr/libexec/PlistBuddy -c "Set :application-identifier ${TEAM_ID}.${TARGET_ID}" "$ENTITLEMENTS" 2>/dev/null || \
        /usr/libexec/PlistBuddy -c "Add :application-identifier string ${TEAM_ID}.${TARGET_ID}" "$ENTITLEMENTS" 2>/dev/null || true
        if /usr/libexec/PlistBuddy -c "Print :keychain-access-groups" "$ENTITLEMENTS" >/dev/null 2>&1; then
            /usr/libexec/PlistBuddy -c "Delete :keychain-access-groups" "$ENTITLEMENTS"
        fi
        /usr/libexec/PlistBuddy -c "Add :keychain-access-groups array" "$ENTITLEMENTS"
        /usr/libexec/PlistBuddy -c "Add :keychain-access-groups:0 string ${TEAM_ID}.${TARGET_ID}" "$ENTITLEMENTS"
        /usr/libexec/PlistBuddy -c "Add :keychain-access-groups:1 string ${TEAM_ID}.*" "$ENTITLEMENTS"
    fi

    echo -e "${GREEN}$(msg entok)${NC}"
    echo ""
    echo "$(msg keychain)"
    /usr/libexec/PlistBuddy -c "Print :keychain-access-groups" "$ENTITLEMENTS" 2>/dev/null || true
else
    echo -e "${YELLOW}$(msg entfail)${NC}"
    read -r -p "$(msg continue)" ANSWER
    case "$ANSWER" in
        y|Y|yes|YES|д|Д|да|Да)
            echo "$(msg skip)"
            ;;
        *)
            echo "$(msg cancel)"
            exit 0
            ;;
    esac
fi

echo ""
echo -e "${YELLOW}[3/7] $(msg perms)${NC}"
chmod -R u+rwX,go+rX "$APP_PATH"
chmod 0755 "$EXECUTABLE"
find "$APP_PATH" -type f \( -name "*.dylib" -o -path "*/Frameworks/*/*" -o -path "*/PlugIns/*/*" \) -exec chmod 0755 {} +

echo ""
echo -e "${YELLOW}[4/7] $(msg sign)${NC}"
if [ "$SIGN_MODE" = "2" ]; then
    while IFS= read -r -d '' bin; do
        if file -b "$bin" | grep -q "Mach-O"; then
            codesign -f -s "$CERT_NAME" "$bin"
        fi
    done < <(find "$APP_PATH" -type f -print0)

    if [ "$ENTITLEMENTS_FOUND" = true ]; then
        codesign -f -s "$CERT_NAME" --entitlements "$ENTITLEMENTS" "$APP_PATH"
    else
        codesign -f -s "$CERT_NAME" "$APP_PATH"
    fi
    codesign --verify --deep --strict --verbose=2 "$APP_PATH"
else
    while IFS= read -r -d '' bin; do
        if file -b "$bin" | grep -q "Mach-O" && [ "$bin" != "$EXECUTABLE" ]; then
            ldid -S "$bin"
        fi
    done < <(find "$APP_PATH" -type f -print0)

    if [ "$ENTITLEMENTS_FOUND" = true ]; then
        ldid -S"$ENTITLEMENTS" "$EXECUTABLE"
    else
        ldid -S "$EXECUTABLE"
    fi
fi

echo ""
echo -e "${YELLOW}[5/7] $(msg structure)${NC}"
DEB_DIR="$WORKDIR/Package"
APP_BASENAME=$(basename "$APP_PATH")
TARGET_APP_DIR="/Applications/$APP_BASENAME"

mkdir -p "$DEB_DIR/DEBIAN"
mkdir -p "$DEB_DIR/Applications"
cp -R "$APP_PATH" "$DEB_DIR/Applications/"

cat > "$DEB_DIR/DEBIAN/postinst" <<EOF
#!/bin/sh
set -e
if command -v uicache >/dev/null 2>&1; then
    uicache -p "$TARGET_APP_DIR" >/dev/null 2>&1 || uicache -a >/dev/null 2>&1 || true
fi
exit 0
EOF

cat > "$DEB_DIR/DEBIAN/postrm" <<EOF
#!/bin/sh
set -e
if [ "\$1" = "remove" ] || [ "\$1" = "purge" ]; then
    if command -v uicache >/dev/null 2>&1; then
        uicache -p "$TARGET_APP_DIR" >/dev/null 2>&1 || uicache -a >/dev/null 2>&1 || true
    fi
fi
exit 0
EOF

chmod 0755 "$DEB_DIR/DEBIAN/postinst" "$DEB_DIR/DEBIAN/postrm"

echo ""
echo -e "${YELLOW}[6/7] $(msg control)${NC}"
cat > "$DEB_DIR/DEBIAN/control" <<EOF
Package: $PACKAGE_ID
Name: $APP_NAME
Version: $VERSION
Architecture: $ARCH
Description: $APP_NAME application
Maintainer: $MAINTAINER
Section: Applications
Priority: optional
EOF

echo ""
echo -e "${YELLOW}[7/7] $(msg cleanup) & $(msg build)${NC}"
find "$DEB_DIR" -name ".DS_Store" -delete
find "$DEB_DIR" -name "._*" -delete
find "$DEB_DIR" -type d -exec chmod 0755 {} +
chmod 0644 "$DEB_DIR/DEBIAN/control"

SAFE_NAME=$(echo "$APP_NAME" | tr -cd '[:alnum:]_-')
if [ -z "$SAFE_NAME" ]; then
    SAFE_NAME="Application"
fi
OUTPUT="$WORKDIR/${SAFE_NAME}.deb"

dpkg-deb --build --root-owner-group "$DEB_DIR" "$OUTPUT"
if [ ! -f "$OUTPUT" ]; then
    echo -e "${RED}Build failed.${NC}"
    exit 1
fi

find "$WORKDIR" \
    -mindepth 1 \
    -maxdepth 1 \
    ! -name "$(basename "$OUTPUT")" \
    -exec rm -rf {} +

echo ""
echo -e "${GREEN}$(msg cleanupdone)${NC}"
echo ""
echo "======================================"
echo -e "${GREEN}$(msg done)${NC}"
echo "======================================"
echo "$(msg app): $APP_NAME"
echo "$(msg bundle): $PACKAGE_ID"
echo "$(msg version): $VERSION"
echo "$(msg deb): $OUTPUT"
echo ""
