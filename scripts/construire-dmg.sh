#!/bin/bash
# Construit PokeMac.app (Release, Apple Silicon + Intel, signature ad hoc) puis build/PokeMac-<version>.dmg.
# Utilisation, depuis n'importe où :   scripts/construire-dmg.sh
# Il faut Xcode. Aucun compte Apple Developer n'est nécessaire.

set -euo pipefail
cd "$(dirname "$0")/.."
racine="$PWD"
sortie="$racine/build"
temporaire="$(mktemp -d)"
trap 'rm -rf "$temporaire"' EXIT

echo "→ Construction de PokeMac.app (Release, universel)…"
journal="$temporaire/xcodebuild.log"
# -file-prefix-map : les chemins de ce Mac ne doivent pas finir dans l'app distribuée.
if ! xcodebuild -project PokeMac/PokeMac.xcodeproj -scheme PokeMac -configuration Release \
    -destination "generic/platform=macOS" -derivedDataPath "$temporaire/DerivedData" \
    ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO \
    CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= \
    DEPLOYMENT_POSTPROCESSING=YES STRIP_INSTALLED_PRODUCT=YES \
    OTHER_SWIFT_FLAGS="\$(inherited) -file-prefix-map $racine=." \
    clean build > "$journal" 2>&1; then
    grep -E "error:" "$journal" || tail -40 "$journal"
    echo "✗ La construction a échoué." >&2
    exit 1
fi
grep -E "warning:" "$journal" | sort -u || true

app="$(find "$temporaire/DerivedData" -type d -name PokeMac.app -not -path "*/Index*" | head -1)"
[ -d "$app" ] || { echo "✗ PokeMac.app introuvable." >&2; exit 1; }
binaire="$app/Contents/MacOS/PokeMac"
version="$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$app/Contents/Info.plist")"

# Xcode ajoute un droit de débogage (get-task-allow) : on le retire et on resigne avec les autres droits.
droits="$temporaire/droits.plist"
codesign -d --entitlements - --xml "$app" > "$droits" 2>/dev/null
/usr/libexec/PlistBuddy -c "Delete :com.apple.security.get-task-allow" "$droits" 2>/dev/null || true
codesign --force --sign - --entitlements "$droits" --generate-entitlement-der "$app" 2>/dev/null

echo "→ Vérification de l'app…"
codesign --verify --deep --strict "$app"
droits="$(codesign -d --entitlements - --xml "$app" 2>/dev/null)"
for droit in com.apple.security.app-sandbox com.apple.security.device.camera \
             com.apple.security.network.client com.apple.security.files.downloads.read-only; do
    [[ "$droits" == *"$droit"* ]] || { echo "✗ Droit manquant : $droit" >&2; exit 1; }
done
[[ "$droits" != *get-task-allow* ]] || { echo "✗ Droit de débogage présent dans l'app." >&2; exit 1; }
for arch in arm64 x86_64; do
    lipo "$binaire" -verify_arch "$arch" || { echo "✗ Architecture manquante : $arch" >&2; exit 1; }
done
[ -f "$app/Contents/Resources/Codeur-face.png" ] || { echo "✗ Images du Codeur absentes." >&2; exit 1; }
if grep -rqaF "$HOME" "$app"; then
    echo "✗ Un chemin personnel se trouve dans l'app :" >&2
    grep -rlaF "$HOME" "$app" >&2
    exit 1
fi

echo "→ Création du .dmg…"
contenu="$temporaire/contenu"
mkdir -p "$contenu" "$sortie"
ditto "$app" "$contenu/PokeMac.app"
ln -s /Applications "$contenu/Applications"
dmg="$sortie/PokeMac-$version.dmg"
hdiutil create -volname "PokéMac" -srcfolder "$contenu" -fs HFS+ -format UDZO -ov -quiet "$dmg"
hdiutil verify -quiet "$dmg"

echo "✓ $dmg ($(du -h "$dmg" | cut -f1 | tr -d ' '), $(lipo -archs "$binaire"))"
shasum -a 256 "$dmg" | cut -d' ' -f1 | sed 's/^/  SHA-256 : /'
