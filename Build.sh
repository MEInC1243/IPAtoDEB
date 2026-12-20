
#!/bin/bash

set -Eeuo pipefail
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'
WORKDIR="$HOME/Desktop/IPA_DEB_Work"

echo "======================================"
echo "           IPA DEB Builder"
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

        ru:notfound) echo "IPA файл не найден." ;;
        en:notfound) echo "IPA file not found." ;;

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

        ru:inputbundle) echo "Введите Package ID" ;;
        en:inputbundle) echo "Enter Package ID" ;;

        ru:inputversion) echo "Введите версию" ;;
        en:inputversion) echo "Enter version" ;;

        ru:inputarch) echo "Введите архитектуру" ;;
        en:inputarch) echo "Enter architecture" ;;

        ru:inputmaintainer) echo "Введите Maintainer" ;;
        en:inputmaintainer) echo "Enter Maintainer" ;;

        ru:signature) echo "Проверка подписи приложения..." ;;
        en:signature) echo "Checking application signature..." ;;

        ru:nosign) echo "Подпись приложения отсутствует или не распознана." ;;
        en:nosign) echo "Application signature is missing or unrecognized." ;;

        ru:entok) echo "Entitlements успешно извлечены." ;;
        en:entok) echo "Entitlements extracted successfully." ;;

        ru:entfail) echo "Не удалось извлечь entitlements." ;;
        en:entfail) echo "Failed to extract entitlements." ;;

        ru:keychain) echo "Keychain Access Groups:" ;;
        en:keychain) echo "Keychain Access Groups:" ;;

        ru:continue) echo "Продолжить без оригинальных entitlements? [y/N]: " ;;
        en:continue) echo "Continue without original entitlements? [y/N]: " ;;

        ru:skip) echo "Продолжаем без оригинальных entitlements." ;;
        en:skip) echo "Continuing without original entitlements." ;;

        ru:cancel) echo "Сборка отменена." ;;
        en:cancel) echo "Build cancelled." ;;

        ru:sign) echo "Обработка подписи..." ;;
        en:sign) echo "Processing signature..." ;;

        ru:structure) echo "Создание структуры DEB..." ;;
        en:structure) echo "Creating DEB structure..." ;;

        ru:control) echo "Создание control..." ;;
        en:control) echo "Creating control..." ;;

        ru:cleanup) echo "Очистка файлов..." ;;
        en:cleanup) echo "Cleaning files..." ;;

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
echo ""
echo "$(msg tools)"
for CMD in unzip dpkg-deb ldid plutil codesign; do
    if ! command -v "$CMD" >/dev/null 2>&1; then
        echo -e "${RED}$(msg missing): $CMD${NC}"
        exit 1
    fi
done
echo ""
read -r -p "$(msg ipa)" IPA_PATH
IPA_PATH="${IPA_PATH/#\~/$HOME}"
if [ ! -f "$IPA_PATH" ]; then
    echo -e "${RED}$(msg notfound)${NC}"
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
APP_NAME=$(/usr/libexec/PlistBuddy \
    -c "Print :CFBundleDisplayName" "$INFO" 2>/dev/null || \
    /usr/libexec/PlistBuddy \
    -c "Print :CFBundleName" "$INFO")
BUNDLE_ID=$(/usr/libexec/PlistBuddy \
    -c "Print :CFBundleIdentifier" "$INFO")
VERSION=$(/usr/libexec/PlistBuddy \
    -c "Print :CFBundleShortVersionString" "$INFO" 2>/dev/null || echo "1.0")
EXEC_NAME=$(/usr/libexec/PlistBuddy \
    -c "Print :CFBundleExecutable" "$INFO")
EXECUTABLE="$APP_PATH/$EXEC_NAME"
if [ ! -f "$EXECUTABLE" ]; then
    echo "Executable not found: $EXECUTABLE"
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
read -r -p "$(msg inputversion) [$VERSION]: " INPUT
VERSION=${INPUT:-$VERSION}
read -r -p "$(msg inputarch) [appletvos-arm64]: " INPUT
ARCH=${INPUT:-appletvos-arm64}
read -r -p "$(msg inputmaintainer) [Unknown]: " INPUT
MAINTAINER=${INPUT:-Unknown}
echo ""
echo -e "${YELLOW}[2/7] $(msg signature)${NC}"
ENTITLEMENTS="$WORKDIR/entitlements.plist"
ENTITLEMENTS_FOUND=false
SIGNATURE_FOUND=false
if codesign -d "$APP_PATH" >/dev/null 2>&1; then
    SIGNATURE_FOUND=true
fi
if [ "$SIGNATURE_FOUND" = true ]; then
    if ldid -e "$EXECUTABLE" > "$ENTITLEMENTS" 2>/dev/null &&
       [ -s "$ENTITLEMENTS" ] &&
       plutil -lint "$ENTITLEMENTS" >/dev/null 2>&1; then
        plutil -convert xml1 "$ENTITLEMENTS"
        ENTITLEMENTS_FOUND=true
        echo -e "${GREEN}$(msg entok)${NC}"
        echo ""
        echo "$(msg keychain)"
        /usr/libexec/PlistBuddy \
            -c "Print :keychain-access-groups" \
            "$ENTITLEMENTS" 2>/dev/null || true
    fi
fi
if [ "$ENTITLEMENTS_FOUND" = false ]; then
    echo -e "${YELLOW}$(msg nosign)${NC}"
    echo "$(msg entfail)"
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
echo -e "${YELLOW}[3/7] $(msg sign)${NC}"
if [ "$ENTITLEMENTS_FOUND" = true ]; then
    ldid -S"$ENTITLEMENTS" "$EXECUTABLE"
else
    echo "$(msg skip)"
fi
echo ""
echo -e "${YELLOW}[4/7] $(msg structure)${NC}"
DEB_DIR="$WORKDIR/Package"
mkdir -p "$DEB_DIR/DEBIAN"
mkdir -p "$DEB_DIR/Applications"
cp -R "$APP_PATH" "$DEB_DIR/Applications/"
echo ""
echo -e "${YELLOW}[5/7] $(msg control)${NC}"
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
echo -e "${YELLOW}[6/7] $(msg cleanup)${NC}"
find "$DEB_DIR" -name ".DS_Store" -delete
find "$DEB_DIR" -name "._*" -delete
echo ""
echo -e "${YELLOW}[7/7] $(msg build)${NC}"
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
