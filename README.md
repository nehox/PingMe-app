# PingMe - Application de Chat iOS

PingMe est une application de chat iOS développée en SwiftUI avec une architecture MVVM moderne et modulaire. L'application se connecte à un backend Vapor pour fournir des fonctionnalités de messagerie en temps réel.

## 🚀 Fonctionnalités

### ✅ Implémentées
- **Authentification** : Inscription et connexion des utilisateurs
- **Liste des conversations** : Affichage et gestion des conversations
- **Chat en temps réel** : Messages instantanés via WebSocket
- **Interface moderne** : Design SwiftUI avec Material Design
- **Gestion des erreurs** : Système d'erreurs centralisé avec alertes
- **Sécurité** : Stockage sécurisé des tokens dans le Keychain
- **Architecture MVVM** : Code organisé et maintenable

### 🔄 Fonctionnalités avancées
- **Reconnexion automatique** : WebSocket avec reconnexion automatique
- **Indicateurs de frappe** : Affichage en temps réel
- **Validation des données** : Validation côté client
- **Pagination** : Chargement des messages par pages
- **Recherche** : Recherche dans les conversations et messages
- **Mode hors ligne** : Gestion des états de connexion

## 📁 Structure du Projet

```
PingMeApp/
├── Models/                    # Modèles de données
│   ├── User.swift            # Modèle utilisateur + auth
│   ├── Conversation.swift    # Modèle conversation
│   └── Message.swift         # Modèle message + WebSocket
├── Services/                  # Services réseau et logique métier
│   ├── APIClient.swift       # Client HTTP générique
│   ├── AuthService.swift     # Service d'authentification
│   ├── ConversationService.swift # Service conversations
│   ├── MessageService.swift  # Service messages
│   └── WebSocketService.swift # Service WebSocket temps réel
├── ViewModels/               # ViewModels MVVM
│   ├── AuthViewModel.swift   # ViewModel authentification
│   ├── ConversationListViewModel.swift # ViewModel liste conversations
│   └── ChatViewModel.swift   # ViewModel chat
├── Views/                    # Vues SwiftUI
│   ├── LoginView.swift       # Vue de connexion
│   ├── RegisterView.swift    # Vue d'inscription
│   ├── ConversationListView.swift # Vue liste conversations
│   ├── ChatView.swift        # Vue de chat
│   ├── MessageRowView.swift  # Composant message
│   └── ConversationRowView.swift # Composant conversation
├── Utilities/                # Utilitaires et configuration
│   ├── AppConfig.swift       # Configuration de l'app
│   ├── ErrorHandler.swift    # Gestion centralisée des erreurs
│   └── KeychainHelper.swift  # Helper pour Keychain
└── Assets.xcassets          # Ressources visuelles
```

## 🔧 Configuration

### 1. Configuration de l'API

Modifiez les URLs dans `AppConfig.swift` pour pointer vers votre backend :

```swift
// Dans AppConfig.swift
static let baseURL = "https://votre-backend.com" // Remplacez par votre URL
static let webSocketURL = "wss://votre-backend.com" // Remplacez par votre URL WebSocket
```

### 2. Endpoints API

L'application consomme les endpoints suivants :

```
POST /auth/register          # Inscription
POST /auth/login            # Connexion
GET  /users/me             # Profil utilisateur
GET  /users                # Liste des utilisateurs
GET  /conversations        # Liste des conversations
POST /conversations        # Créer une conversation
GET  /conversations/{id}/messages  # Messages d'une conversation
POST /conversations/{id}/messages # Envoyer un message
WebSocket: /chat/{conversationId} # Messages temps réel
```

### 3. Modèles JSON attendus

#### Utilisateur
```json
{
  "id": "uuid",
  "username": "string",
  "email": "string",
  "created_at": "ISO8601",
  "updated_at": "ISO8601"
}
```

#### Conversation
```json
{
  "id": "uuid",
  "title": "string?",
  "participants": [User],
  "last_message": Message?,
  "created_at": "ISO8601",
  "updated_at": "ISO8601"
}
```

#### Message
```json
{
  "id": "uuid",
  "content": "string",
  "sender": User,
  "conversation_id": "uuid",
  "created_at": "ISO8601",
  "updated_at": "ISO8601"
}
```

## 🏗️ Installation et Lancement

### Prérequis
- Xcode 15.0+
- iOS 17.0+
- Swift 5.9+

### Étapes d'installation

1. **Cloner le projet** (si depuis un repo)
   ```bash
   git clone <url-du-repo>
   cd PingMeApp
   ```

2. **Ouvrir dans Xcode**
   ```bash
   open PingMeApp.xcodeproj
   ```

3. **Configurer l'URL de l'API**
   - Ouvrir `Utilities/AppConfig.swift`
   - Modifier `baseURL` et `webSocketURL`

4. **Lancer l'application**
   - Sélectionner un simulateur ou device
   - Appuyer sur ▶️ (Cmd+R)

## 🔒 Sécurité

### Stockage sécurisé
- **Tokens** : Stockés dans le Keychain iOS
- **Données utilisateur** : Chiffrées dans le Keychain
- **Validation** : Validation côté client et serveur

### Headers d'authentification
```
Authorization: Bearer <token>
Content-Type: application/json
```

## 🧪 Architecture MVVM

### Modèles (Models)
- Structures Codable pour la sérialisation JSON
- Validation et logique métier simple

### Vues (Views)
- SwiftUI pures, sans logique métier
- Binding avec les ViewModels
- Composants réutilisables

### ViewModels
- ObservableObject avec @Published
- Gestion des états de l'UI
- Communication avec les Services

### Services
- Logique métier et appels réseau
- Singleton pour la cohérence des données
- Gestion des erreurs et retry logic

## 🔮 Évolutions futures

### Fonctionnalités prévues
- [ ] **Persistance locale** : CoreData/SQLite pour le mode hors ligne
- [ ] **Notifications push** : Notifications des nouveaux messages
- [ ] **Médias** : Partage d'images et fichiers
- [ ] **Groupes** : Gestion avancée des groupes
- [ ] **Statuts** : Statuts en ligne/hors ligne
- [ ] **Réactions** : Réactions aux messages
- [ ] **Profils** : Avatars et profils détaillés

### Améliorations techniques
- [ ] **Tests unitaires** : Couverture de tests complète
- [ ] **Tests UI** : Tests d'interface automatisés
- [ ] **CI/CD** : Pipeline de déploiement automatique
- [ ] **Monitoring** : Analytics et crash reporting
- [ ] **Performance** : Optimisations et lazy loading

## 🐛 Débogage

### Logs de débogage
En mode debug, l'application affiche des logs détaillés :
- ✅ Actions réussies
- 🚨 Erreurs avec détails
- 🔌 États WebSocket
- 📨 Messages reçus/envoyés

### Problèmes courants

1. **Connexion impossible**
   - Vérifier l'URL dans `AppConfig.swift`
   - S'assurer que le backend est démarré
   - Vérifier la connectivité réseau

2. **WebSocket ne se connecte pas**
   - Vérifier l'URL WebSocket
   - S'assurer que le token est valide
   - Vérifier les logs de connexion

3. **Messages non reçus**
   - Vérifier la connexion WebSocket
   - S'assurer que les IDs de conversation sont corrects
   - Vérifier les logs des messages

## 📝 Commits sémantiques

Le projet suit les conventions de commits sémantiques :

```bash
# Fonctionnalités
git commit -m "feat: implement user authentication"
git commit -m "feat: add real-time messaging"
git commit -m "feat: add conversation list"

# Corrections
git commit -m "fix: resolve WebSocket reconnection issue"
git commit -m "fix: handle network errors gracefully"

# Configuration
git commit -m "chore: setup project structure"
git commit -m "chore: configure API endpoints"

# Documentation
git commit -m "docs: add setup instructions"
git commit -m "docs: update API documentation"
```

## 🤝 Contribution

1. Fork le projet
2. Créer une branche feature (`git checkout -b feature/AmazingFeature`)
3. Commit les changements (`git commit -m 'feat: add amazing feature'`)
4. Push vers la branche (`git push origin feature/AmazingFeature`)
5. Ouvrir une Pull Request

## 📄 Licence

Ce projet est sous licence MIT. Voir le fichier `LICENSE` pour plus de détails.

## 📞 Support

Pour toute question ou support :
- 📧 Email : support@pingme.app
- 💬 Issues GitHub : [Créer une issue](https://github.com/votre-repo/issues)
- 📱 Discord : [Serveur de développement](https://discord.gg/votre-serveur)

---

**Développé avec ❤️ en SwiftUI**
