#!/bin/bash

# PingMe App - Setup Script
# Ce script configure automatiquement l'application iOS

set -e

echo "🚀 Configuration de PingMe App..."
echo ""

# Couleurs pour l'affichage
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Fonction d'affichage
print_step() {
    echo -e "${BLUE}📋 $1${NC}"
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️ $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Vérification des prérequis
print_step "Vérification des prérequis..."

if ! command -v xcodebuild &> /dev/null; then
    print_error "Xcode n'est pas installé. Please install Xcode from the App Store."
    exit 1
fi

if ! command -v git &> /dev/null; then
    print_error "Git n'est pas installé. Please install Git."
    exit 1
fi

print_success "Prérequis OK"

# Configuration du projet
print_step "Configuration du projet Xcode..."

# Vérifier si le projet existe
if [ ! -f "PingMeApp.xcodeproj/project.pbxproj" ]; then
    print_error "Le projet Xcode n'existe pas dans ce répertoire"
    exit 1
fi

print_success "Projet Xcode trouvé"

# Configuration des URLs
print_step "Configuration des URLs de l'API..."

read -p "🔧 URL de votre backend (ex: http://localhost:8080): " BACKEND_URL
read -p "🔧 URL WebSocket (ex: ws://localhost:8080): " WEBSOCKET_URL

if [ -z "$BACKEND_URL" ]; then
    BACKEND_URL="http://localhost:8080"
    print_warning "URL par défaut utilisée: $BACKEND_URL"
fi

if [ -z "$WEBSOCKET_URL" ]; then
    WEBSOCKET_URL="ws://localhost:8080"
    print_warning "URL WebSocket par défaut utilisée: $WEBSOCKET_URL"
fi

# Mise à jour du fichier AppConfig.swift
print_step "Mise à jour de la configuration..."

sed -i '' "s|static let baseURL = \".*\"|static let baseURL = \"$BACKEND_URL\"|g" PingMeApp/Utilities/AppConfig.swift
sed -i '' "s|static let webSocketURL = \".*\"|static let webSocketURL = \"$WEBSOCKET_URL\"|g" PingMeApp/Utilities/AppConfig.swift

print_success "Configuration mise à jour"

# Test de compilation
print_step "Test de compilation du projet..."

if xcodebuild -project PingMeApp.xcodeproj -scheme PingMeApp -destination 'platform=iOS Simulator,name=iPhone 15' build > /dev/null 2>&1; then
    print_success "Compilation réussie"
else
    print_warning "La compilation a échoué. Vérifiez les erreurs dans Xcode."
fi

# Instructions finales
echo ""
echo "🎉 Configuration terminée!"
echo ""
echo -e "${BLUE}📋 Prochaines étapes:${NC}"
echo "1. 🚀 Démarrez votre backend Vapor sur $BACKEND_URL"
echo "2. 📱 Ouvrez PingMeApp.xcodeproj dans Xcode"
echo "3. ▶️  Lancez l'application (Cmd+R)"
echo "4. 👤 Créez un compte ou connectez-vous"
echo ""
echo -e "${BLUE}🔍 Debug:${NC}"
echo "- Les logs détaillés sont disponibles dans la console Xcode"
echo "- Vérifiez que votre backend expose tous les endpoints requis"
echo "- Consultez le README.md pour plus d'informations"
echo ""
echo -e "${GREEN}✨ Happy coding!${NC}"
