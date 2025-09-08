# 📝 Exemples d'utilisation - PingMe App

Ce fichier contient des exemples concrets d'utilisation de l'application PingMe.

## 🚀 Démarrage rapide

### 1. Configuration de base

```swift
// Dans AppConfig.swift - modifiez ces URLs
static let baseURL = "http://your-backend.com"
static let webSocketURL = "ws://your-backend.com"
```

### 2. Premier lancement

1. Lancez votre backend Vapor
2. Ouvrez l'app iOS 
3. Créez un compte avec :
   - Username: `johndoe` (3+ caractères, alphanumériques)
   - Email: `john@example.com` (format valide requis)
   - Password: `Password123` (8+ caractères, majuscule + chiffre)

## 💬 Utilisation du chat

### Créer une conversation

1. Appuyez sur ➕ dans la liste des conversations
2. Sélectionnez un ou plusieurs utilisateurs
3. (Optionnel) Ajoutez un titre pour les groupes
4. Appuyez sur "Create"

### Envoyer des messages

1. Ouvrez une conversation
2. Tapez votre message (max 1000 caractères)
3. Appuyez sur ↗️ ou Entrée pour envoyer
4. Le message apparaît instantanément via WebSocket

### Fonctionnalités avancées

- **Indicateurs de frappe** : Automatiques pendant la saisie
- **Historique** : Scroll vers le haut pour charger plus de messages  
- **Suppression** : Long press sur vos messages → "Delete"
- **Copie** : Long press sur n'importe quel message → "Copy"
- **Recherche** : Utilisez la barre de recherche en haut

## 🔧 Intégration backend

### Format des réponses JSON

#### Authentification
```json
POST /auth/login
{
  "email": "user@example.com",
  "password": "password123"
}

Response:
{
  "user": {
    "id": "uuid-here",
    "username": "johndoe", 
    "email": "user@example.com",
    "created_at": "2024-01-01T00:00:00Z",
    "updated_at": "2024-01-01T00:00:00Z"
  },
  "token": "jwt-token-here"
}
```

#### Messages WebSocket
```json
{
  "type": "new_message",
  "data": {
    "message": {
      "id": "uuid-here",
      "content": "Hello world!",
      "sender": { /* User object */ },
      "conversation_id": "uuid-here", 
      "created_at": "2024-01-01T00:00:00Z",
      "updated_at": "2024-01-01T00:00:00Z"
    }
  }
}
```

### Headers requis

```http
Authorization: Bearer your-jwt-token
Content-Type: application/json
Accept: application/json
```

## 🎯 Cas d'usage typiques

### 1. Chat 1-on-1
```
User A → Ouvre l'app → Crée conversation avec User B → Écrit message
User B → Reçoit notification → Ouvre conversation → Répond
Messages synchronisés en temps réel via WebSocket
```

### 2. Chat de groupe
```
User A → Crée groupe "Team Project" → Ajoute Users B, C, D
User B → Écrit "Hello team!" → Tous les participants le voient
User C → Répond → Notification pour A, B, D
```

### 3. Reconnexion réseau
```
User A → Écrit message → Perte réseau → Message en attente
Réseau restauré → WebSocket reconnecte → Message envoyé automatiquement
```

## 🔍 Debug et troubleshooting

### Vérifier la connexion API

```swift
// Dans un playground ou debug console
let healthCheck = APIClient.shared.healthCheck()
// Doit retourner true si le backend répond
```

### Logs WebSocket

En mode debug, recherchez ces messages dans la console :
```
🔌 Attempting to connect to WebSocket: ws://localhost:8080/chat/uuid
🔌 WebSocket connected successfully  
📨 Received new message from username
🔌 WebSocket error: Connection lost
🔌 Scheduling reconnect attempt 1/5
```

### Erreurs communes

1. **"Network Error"** → Vérifiez l'URL du backend
2. **"Unauthorized"** → Token expiré, reconnectez-vous  
3. **"WebSocket failed"** → Vérifiez l'URL WebSocket
4. **Messages non reçus** → Vérifiez les logs de connexion

## 🧪 Tests manuels

### Checklist de fonctionnalités

- [ ] ✅ Inscription avec validation des champs
- [ ] ✅ Connexion avec email/password  
- [ ] ✅ Liste des conversations avec derniers messages
- [ ] ✅ Recherche dans les conversations
- [ ] ✅ Création de conversation 1-on-1
- [ ] ✅ Création de groupe avec titre
- [ ] ✅ Envoi de messages en temps réel
- [ ] ✅ Réception de messages via WebSocket
- [ ] ✅ Indicateurs de frappe
- [ ] ✅ Chargement de l'historique (scroll up)
- [ ] ✅ Suppression de ses propres messages
- [ ] ✅ Copie de messages
- [ ] ✅ Reconnexion automatique WebSocket
- [ ] ✅ Gestion des états de connexion
- [ ] ✅ Stockage sécurisé des tokens
- [ ] ✅ Déconnexion et nettoyage

### Scénarios de test

1. **Connexion/Déconnexion**
   - Créer compte → Se déconnecter → Se reconnecter
   - Fermer app → Rouvrir (doit rester connecté)

2. **Messagerie temps réel**  
   - Deux simulateurs avec comptes différents
   - Envoyer messages → Vérifier réception instantanée
   - Couper WiFi → Rétablir → Vérifier reconnexion

3. **Interface responsive**
   - Tester sur iPhone/iPad
   - Mode portrait/paysage  
   - Accessibilité VoiceOver

## 🚀 Déploiement

### Variables d'environnement

```swift
// Pour la production, utilisez des URLs HTTPS
static let baseURL = "https://api.pingme.app"
static let webSocketURL = "wss://api.pingme.app"
```

### Configuration App Store

1. Mise à jour des icônes d'app
2. Ajout des captures d'écran
3. Configuration des permissions (réseau, notifications)
4. Tests sur devices physiques

## 📈 Monitoring et analytics

### Métriques importantes à surveiller

- Taux de connexion WebSocket réussies
- Temps de réponse des API calls
- Erreurs de reconnexion WebSocket  
- Crashs liés au réseau
- Performance de l'UI (FPS, mémoire)

### Logs de production

```swift
// Activez uniquement les logs critiques en production
#if !DEBUG
AppConfig.enableNetworkLogging = false
AppConfig.enableWebSocketLogging = false  
#endif
```

## 🎨 Personnalisation

### Thèmes et couleurs

```swift
// Dans Assets.xcassets, modifiez:
AccentColor → Couleur principale de l'app
// Ou dans le code:
.foregroundStyle(.blue) → .foregroundStyle(.yourCustomColor)
```

### Messages personnalisés

```swift
// Dans ErrorHandler.swift
case .networkError(let message):
    return "Problème de connexion: \(message)"
// Changez les messages selon votre langue/audience
```

---

**💡 Astuce**: Consultez les logs de la console Xcode en mode debug pour un debugging détaillé !
