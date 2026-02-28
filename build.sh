#!/bin/bash
# ============================================================
# build.sh — Crea un .app bundle válido para macOS arm64
# Uso: chmod +x build.sh && ./build.sh
# ============================================================
set -e

APP_NAME="RemindMe"
BUNDLE_ID="com.tuapp.remindme"
BUNDLE="${APP_NAME}.app"
BUILD_DIR=".build/arm64-apple-macosx/release"

echo "🔨 Compilando ${APP_NAME} para arm64..."
swift build -c release --arch arm64

echo "📦 Creando bundle ${BUNDLE}..."
rm -rf "${BUNDLE}"
mkdir -p "${BUNDLE}/Contents/MacOS"
mkdir -p "${BUNDLE}/Contents/Resources"

# Copiar ejecutable
cp "${BUILD_DIR}/${APP_NAME}" "${BUNDLE}/Contents/MacOS/"

# Copiar Info.plist
cp "Info.plist" "${BUNDLE}/Contents/"

# Copiar icono si existe
if [ -f "Resources/AppIcon.icns" ]; then
    cp "Resources/AppIcon.icns" "${BUNDLE}/Contents/Resources/"
    echo "🎨 Ícono copiado"
fi

# Hacer ejecutable
chmod +x "${BUNDLE}/Contents/MacOS/${APP_NAME}"

echo ""
echo "✅ Bundle creado: ${BUNDLE}"
echo ""
echo "Para correr:"
echo "  open ${BUNDLE}"
echo ""
echo "Para instalar en /Applications:"
echo "  cp -r ${BUNDLE} /Applications/"
echo ""
echo "⚠️  Nota: La primera vez macOS puede bloquear la app."
echo "   Ve a Preferencias → Seguridad → 'Abrir de todas formas'"
