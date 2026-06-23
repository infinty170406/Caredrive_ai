# Caredrive AI - Frontend

Bienvenue dans le dépôt frontend du projet **Caredrive AI**.

L'application doit être développée en **Flutter**. Ce document décrit l'architecture et les conventions à respecter par les développeurs frontend pour garantir la qualité, la maintenabilité et la scalabilité du code.

Les maquettes et le design se trouvent initialement dans le dossier des vidéos (`/home/skyfall/Vidéos/nouveau dossier`).

---

## 🛠️ Stack Technologique
- **Framework** : Flutter
- **Langage** : Dart
- **State Management** : Riverpod (Recommandé) ou BLoC (selon préférence, mais Riverpod est privilégié pour sa modernité).
- **Navigation** : GoRouter (pour une gestion déclarative des routes, très utile pour le web/deeplinking).
- **Injection de dépendances** : Gérée nativement avec Riverpod ou via `get_it` si BLoC est utilisé.

---

## 📐 Architecture

Nous utilisons une architecture orientée **"Feature-first"** (par fonctionnalité) combinée aux principes de la **Clean Architecture** (ou MVVM).
Cela signifie que le code est divisé par fonctionnalité, et dans chaque fonctionnalité, on sépare la logique métier, l'accès aux données et l'interface utilisateur.

### Arborescence du projet

L'architecture des dossiers doit être organisée comme suit :

```text
lib/
│
├── core/                       # Code partagé et réutilisable dans toute l'application
│   ├── constants/              # Constantes (couleurs, dimensions, styles, clés d'API)
│   ├── errors/                 # Gestion des erreurs (exceptions, failures)
│   ├── network/                # Intercepteurs HTTP, client dio/http de base
│   ├── routes/                 # Configuration GoRouter
│   ├── theme/                  # Thèmes (Light/Dark mode)
│   ├── utils/                  # Fonctions utilitaires, extensions
│   └── widgets/                # Widgets UI génériques et réutilisables (Boutons, TextFields, etc.)
│
├── features/                   # Fonctionnalités de l'application
│   ├── auth/                   # Exemple : Fonctionnalité d'authentification
│   │   ├── data/               # Couche Données (Modèles, Sources de données, Repositories)
│   │   │   ├── models/         # Modèles de données (avec fromJson/toJson)
│   │   │   ├── datasources/    # Appels API (Remote) ou base de données locale (Local)
│   │   │   └── repositories/   # Implémentation des repositories
│   │   ├── domain/             # Couche Domaine (Entités, Repositories abstraits, Use cases)
│   │   │   ├── entities/       # Entités métier pures
│   │   │   ├── repositories/   # Interfaces des repositories
│   │   │   └── usecases/       # Cas d'utilisation (Logique métier)
│   │   └── presentation/       # Couche UI (Écrans, Widgets, State Management)
│   │       ├── providers/      # Providers (Riverpod) ou Blocs (BLoC)
│   │       ├── screens/        # Écrans complets (Pages)
│   │       └── widgets/        # Widgets spécifiques à la fonctionnalité
│   │
│   └── home/                   # Autre fonctionnalité (ex: Accueil)
│       └── ...
│
├── l10n/                       # Fichiers de traduction (ARB) pour l'i18n
│
└── main.dart                   # Point d'entrée de l'application
```

---

## 🎨 Design et UI

Les designs se trouvent dans `/home/skyfall/Vidéos/nouveau dossier` sous forme d'images (1.png à 10.png, screen.png).
Le développeur frontend devra :
1. **Analyser les écrans** : Identifier les composants réutilisables (boutons, barres de navigation, champs de texte) et les créer dans `lib/core/widgets/`.
2. **Définir le thème** : Extraire les couleurs, les typographies, et les marges depuis les maquettes pour les implémenter dans `lib/core/theme/` et `lib/core/constants/`.
3. **Respecter le "Pixel-Perfect"** : L'intégration UI doit être la plus fidèle possible aux maquettes fournies.
4. **Responsivité** : L'application doit s'adapter de manière fluide aux différentes tailles d'écrans (Mobile, voire Tablette si pertinent).

---

## ⚙️ Bonnes pratiques (Guidelines)

1. **Clean Code** : Gardez les fichiers courts et les classes ayant une seule responsabilité (Single Responsibility Principle).
2. **Nommage** :
   - Fichiers et dossiers : `snake_case` (ex: `home_screen.dart`).
   - Classes : `PascalCase` (ex: `HomeScreen`).
   - Variables et fonctions : `camelCase` (ex: `loginUser()`).
3. **Immutabilité** : Préférez l'utilisation de `const` pour les widgets autant que possible afin d'optimiser les performances.
4. **Modèles de données** : Utilisez des packages comme `freezed` et `json_serializable` pour générer du code robuste (modèles immuables, copies, sérialisation).

---

## 🚀 Commencer le développement

1. Initialiser le projet Flutter :
   ```bash
   flutter create .
   ```
2. Ajouter les dépendances principales dans `pubspec.yaml` (ex: `flutter_riverpod`, `go_router`, `dio`, `freezed`, etc.).
3. Commencer par structurer les dossiers `core/` et définir le thème (ThemeData).
4. Développer l'application feature par feature (ex: Commencer par la feature `auth`).

Bon code !
