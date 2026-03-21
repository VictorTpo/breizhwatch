# breizhwatch – Garmin Connect IQ Watchface

## Objectif du projet
Cadran de montre pour Garmin Forerunner 255 affichant les km courus sur les **7 derniers jours glissants** (pas la semaine calendaire qui repart à zéro le lundi).

---

## Environnement de développement Garmin Connect IQ

### Le langage : Monkey C
- Syntaxe proche de Java/JavaScript, typé optionnellement
- Fichiers `.mc` (Monkey C)
- Compilé pour tourner sur les montres Garmin via la **Connect IQ Virtual Machine**
- Types de base : `Number`, `Long`, `Float`, `Double`, `String`, `Boolean`, `Array`, `Dictionary`
- Tout peut être `null` → toujours vérifier avant d'utiliser
- Pas de gestion d'exceptions obligatoire mais disponible avec `try/catch`

### SDK et outils
- **Connect IQ SDK** : à installer via Garmin's SDK Manager
- **Extension VS Code** : `Monkey C` (Garmin) — build, simulate, debug
- **Simulateur** : `Monkey C: Run No Device` dans VS Code pour tester sans montre
- **monkey.jungle** : fichier de config du projet (équivalent d'un Makefile/package.json)
- **manifest.xml** : métadonnées de l'app (id, type, permissions, devices cibles)

### Structure du projet
```
breizhwatch/
├── manifest.xml              # Métadonnées : id app, permissions, appareils
├── monkey.jungle             # Config de build
├── source/
│   ├── breizhwatchApp.mc     # Point d'entrée (AppBase) + onSettingsChanged
│   ├── breizhwatchView.mc    # Logique d'affichage (WatchFace) → c'est ici qu'on code
│   └── breizhwatchBackground.mc  # Drawable pour le fond (couleur de fond)
└── resources/
    ├── layouts/layout.xml    # Positions des éléments UI (labels, drawables)
    ├── settings/
    │   ├── properties.xml    # Valeurs par défaut des settings
    │   └── settings.xml      # UI des settings dans l'app Garmin Connect
    └── strings/strings.xml   # Chaînes de caractères localisées
```

---

## Cycle de vie d'un WatchFace

```
initialize()    → constructeur, appelé une fois
onLayout(dc)    → charge le layout XML, appelé une fois
onShow()        → la watchface est au premier plan
onUpdate(dc)    → mise à jour de l'affichage (appelé ~1/min en veille, plus souvent actif)
onHide()        → la watchface passe en arrière-plan
onEnterSleep()  → la montre passe en mode basse conso
onExitSleep()   → la montre se réveille
```

**Le seul endroit où dessiner/mettre à jour l'UI = `onUpdate(dc)`.**

---

## APIs clés utilisées dans ce projet

### `Toybox.System`
```monkey-c
var clockTime = System.getClockTime();
clockTime.hour   // 0-23
clockTime.min    // 0-59
```

### `Toybox.ActivityMonitor`
Nécessite la **permission `UserActivityHistory`** dans `manifest.xml` pour `getHistory()`.

```monkey-c
// Activité du jour en cours
var info = ActivityMonitor.getInfo();
info.distance   // distance en centimètres (Long)

// Historique des jours précédents (du plus récent au plus ancien)
// Retourne un Array d'ActivityMonitor.Info
var history = ActivityMonitor.getHistory();
history[0].distance  // hier, en centimètres
history[1].distance  // avant-hier, etc.
```

**Conversion :** centimètres → km : `distance / 100000.0`

### `Toybox.WatchUi`
- `WatchUi.requestUpdate()` → force un appel à `onUpdate`
- `View.findDrawableById("LabelId")` → récupère un élément du layout XML

### `Toybox.Application.Properties`
```monkey-c
Application.Properties.getValue("MaCle")  // lit un setting utilisateur
```

---

## Layout XML

Les éléments UI sont déclarés dans `resources/layouts/layout.xml`.

```xml
<label id="MonLabel"
       x="center"          <!-- position X : valeur px ou "center" -->
       y="130"             <!-- position Y en px depuis le haut -->
       font="Graphics.FONT_MEDIUM"
       justification="Graphics.TEXT_JUSTIFY_CENTER"
       color="Graphics.COLOR_WHITE" />
```

L'écran du **Forerunner 255 est circulaire, 260×260 px**. Centre = (130, 130).

Pour récupérer le label dans le code :
```monkey-c
var label = View.findDrawableById("MonLabel") as Text;
label.setText("42.0 km");
label.setColor(Graphics.COLOR_WHITE);
```

---

## Permissions dans manifest.xml

```xml
<iq:permissions>
    <iq:uses-permission id="UserActivityHistory"/>
</iq:permissions>
```

Sans cette permission, `ActivityMonitor.getHistory()` retourne `null` ou plante.

---

## Plan d'implémentation (7 jours glissants)

### Étape 1 — Permission
Ajouter `UserActivityHistory` dans `manifest.xml`.

### Étape 2 — Layout
Ajouter un label `KmLabel` dans `layout.xml`, positionné sous l'heure.

### Étape 3 — Calcul dans `onUpdate`
```
total = distance aujourd'hui (getInfo().distance)
      + somme des 6 jours précédents (getHistory()[0..5].distance)
km = total / 100000.0
```

### Étape 4 — Affichage
```monkey-c
var kmLabel = View.findDrawableById("KmLabel") as Text;
kmLabel.setText(km.format("%.1f") + " km");
```

---

## Commandes utiles VS Code (palette de commandes `Cmd+Shift+P`)

| Commande | Action |
|---|---|
| `Monkey C: Build Current Project` | Compile |
| `Monkey C: Run No Device` | Simulateur (choisir FR255) |
| `Monkey C: Edit Application` | Modifier les attributs du manifest |
| `Monkey C: Edit Permissions` | Gérer les permissions |
| `Monkey C: Set Products` | Cibler des appareils spécifiques |

---

## Gotchas importants

- **Toujours vérifier `null`** avant d'accéder à une propriété d'ActivityMonitor
- `getHistory()` peut retourner moins de 6 éléments si la montre vient d'être réinitialisée
- La distance est en **centimètres**, pas en mètres
- Le simulateur ne simule pas l'historique d'activité → tester sur vraie montre pour valider les km
- `Application.Properties` remplace l'ancien `getProperty()` (déprécié depuis SDK 3.1)
