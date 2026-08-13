# Design consolidé — Labels gmail-style : coexistence JMAP standard keywords + Labels propriétaires

**Date** : 2026-08-13
**Branche de référence** : `feat/jmap-standard-keywords` (post-PR #4756)
**Auteur** : Michel-Marie Maudet + Claude (autonomous session)
**Référence** : [étude de faisabilité](../tmail-flutter-labels-gmail-study.md) (twaky/docs)

---

## Rappel architecture

Les deux types de labels convergent sur `Email.keywords` (`Map<KeyWordIdentifier, bool>` RFC 8621).

- **System keywords** : `$flagged`, `$seen`, `$draft`, `$junk`, `$notjunk`, `$answered`, `$forwarded`, `$phishing`, `$mdnsent`, `$unsubscribe`, `needs-action`, `event` — traités par l'UI (étoile, badge lu/non-lu, etc.), filtrés hors des chips par `isSystemKeyword`.
- **User labels** : objets `Label` côté serveur (`com:linagora:params:jmap:labels`) avec `id`, `displayName`, `color`, CRUD via `Label/set`.
- **Orphan keywords** : tout keyword JMAP posé par un outil tiers non mappé côté serveur → chip temporaire avec couleur déterministe.

Le modèle `Label` (`labels/lib/model/label.dart`) sert de support à tous les types. `getLabelList` (`presentation_email_extension.dart`) fait la fusion en deux passes. Pas de nouveau modèle à créer : enrichir `Label` avec `LabelOrigin? origin` (nullable, rétrocompatible) suffit.

---

## Ordre de merge recommandé

```
PR-A → PR-B → PR-C
                ↘
                 PR-E → PR-F
PR-D (indépendant de B/C mais consomme PR-A)
PR-G (cross-cutting, en parallèle des autres)
```

---

## PR-A : `LabelOrigin` enum + dictionnaire system display names

**Branche** : `feat/labels-origin-enum`

### Objectif

Poser la fondation sémantique qui distingue les trois catégories de labels dans toute l'UI. Débloque PR-B, PR-C, PR-D, PR-E.

### Fichiers à créer

| Fichier | Action |
|---------|--------|
| `labels/lib/model/label_origin.dart` | **Créer** — enum `LabelOrigin { system, user, orphan }` |
| `test/labels/lib/model/label_origin_test.dart` | **Créer** — tests unitaires enum |
| `test/model/lib/extensions/keyword_identifier_display_name_test.dart` | **Créer** — tests dictionnaire display names |

### Fichiers à modifier

| Fichier | Modification |
|---------|-------------|
| `labels/lib/model/label.dart` | Ajouter `import`, champ `LabelOrigin? origin`, l'inclure dans `props` et `copyWith` |
| `labels/lib/extensions/label_extension.dart` | Mettre à jour `copyWith` pour passer `origin` |
| `model/lib/extensions/keyword_identifier_extension.dart` | Ajouter `systemKeywordDisplayNames` (Map statique) + helper `displayNameForKeyword(String)` |

### Interfaces produites

```dart
// labels/lib/model/label_origin.dart
enum LabelOrigin { system, user, orphan }

// labels/lib/model/label.dart  (champ ajouté)
LabelOrigin? origin;

// model/lib/extensions/keyword_identifier_extension.dart (méthodes ajoutées)
static const Map<String, String> systemKeywordDisplayNames = { ... };
static String displayNameForKeyword(String keyword);
```

### Interfaces consommées

- `Label` (existant) — étendu, rétrocompatible (nullable)
- `KeyWordIdentifier` (existant) — extension ajoutée

### Effort estimé

1 jour (environ 4h implémentation + tests)

### Dépendances

Aucune — c'est la PR fondatrice.

### Stratégie de test

- **Unit** : `test/labels/lib/model/label_origin_test.dart` — vérifier que l'enum a bien 3 valeurs, que `LabelOrigin.system.name == 'system'`.
- **Unit** : `test/model/lib/extensions/keyword_identifier_display_name_test.dart` — couvrir tous les keywords du dictionnaire + fallback pour un keyword inconnu.
- **Régression** : tous les tests existants passent sans modification (champ nullable, `props` sans régression Equatable).

### Risques upstream

- `labels/lib/model/label.dart` : risque faible, peu touché depuis la PR #4756.
- `model/lib/extensions/keyword_identifier_extension.dart` : risque modéré — ce fichier évolue à chaque feature qui ajoute un keyword (e.g. `$unsubscribe`). Rebase probable si une PR upstream modifie `systemKeywords`.
- Mitigation : ajouter uniquement des membres statiques `const` / `static` qui ne touche pas les membres existants → conflit de merge trivial.

---

## PR-B : Chips orphan/system cliquables (navigation `hasKeyword`)

**Branche** : `feat/labels-clickable-chips`  
**Base** : `main` upstream (rebased indépendamment de PR-A pour faciliter la review)

### Objectif

Rendre les chips générés par `getLabelList` pour les orphan keywords cliquables, en naviguant vers un filtre `hasKeyword` sans passer par `PresentationLabelMailbox.initial(label)` (qui requiert `label.id != null`).

### Fichiers à modifier

| Fichier | Modification |
|---------|-------------|
| `lib/features/labels/presentation/widgets/label_list_widget.dart` | Ajouter `Function(Label)?` `onOrphanTap` + `onSystemTap`, passer au `LabelWidget` |
| `lib/features/labels/presentation/widgets/label_widget.dart` | Ajouter `VoidCallback? onTap` et brancher sur `GestureDetector` |
| `lib/features/thread/presentation/thread_view.dart` (ou son équivalent) | Câbler `onOrphanTap` → dispatch action filtre `hasKeyword` |
| `lib/features/email/presentation/email_view.dart` | Idem |
| `lib/features/mailbox_dashboard/presentation/` | Ajouter `SearchEmailFilter` par `hasKeyword` pour les orphan chips |

### Interfaces produites

```dart
// label_list_widget.dart
final Function(Label label)? onLabelTap;

// label_widget.dart
final VoidCallback? onTap;
```

### Interfaces consommées

- `LabelOrigin` (PR-A) — pour distinguer orphan/system/user dans le handler de tap
- `SearchEmailFilter.label` (existant) — extension nécessaire pour accepter un `Label` sans `id`

### Effort estimé

2 jours

### Dépendances

- Consomme `LabelOrigin` de **PR-A** (soft dependency — peut fonctionner sans en traitant tout chip sans `id` comme orphan).
- PR-A facilitera la distinction visuelle mais n'est pas bloquant pour le clic.

### Stratégie de test

- **Widget test** : `LabelWidget` avec `onTap` non null → `GestureDetector` actif → tap déclenche callback.
- **Widget test** : `LabelTagListWidget` avec `onLabelTap` → propagé au bon chip.
- **Integration** : clic sur chip orphan → filtre `hasKeyword` appliqué dans la liste de threads.

### Risques upstream

- `label_list_widget.dart` et `label_widget.dart` : modifiés régulièrement pour les features label. Rebase probable.
- `thread_view.dart` : fichier très actif upstream. Préférer un mixin ou extension pour limiter la surface de conflit.
- Risque principal : `PresentationLabelMailbox.initial(label)` crash si `label.id == null`. Guard explicite requis avant tout appel à `.initial()` pour les chips orphan.

---

## PR-C : `AddLabelToEmailModal` — section system keywords + distinction visuelle

**Branche** : `feat/labels-add-modal-system`  
**Base** : `main` upstream (ou rebased sur PR-A si `LabelOrigin` est nécessaire pour l'affichage)

### Objectif

Étendre `AddLabelToEmailModal` pour afficher une section "System keywords" (Show/Hide par préférence locale) au-dessus de la section user labels existante. Distinguer visuellement system vs user.

### Fichiers à modifier

| Fichier | Modification |
|---------|-------------|
| `lib/features/labels/presentation/widgets/add_label_to_email_modal.dart` | Ajouter section system, distinction visuelle, réorganiser les listes |
| `lib/features/labels/presentation/mixin/add_label_to_email_mixin.dart` | Guard supplémentaire pour keywords `readOnly` |
| `lib/features/labels/presentation/controller/label_controller.dart` | Exposer `systemLabels` (synthétisés depuis `systemKeywords` dictionnaire) |

### Interfaces produites

```dart
// label_controller.dart
List<Label> get systemLabels; // Labels synthétiques pour la section system
```

### Interfaces consommées

- `systemKeywordDisplayNames` de **PR-A** (pour les display names de la section system)
- `LabelOrigin` de **PR-A** (pour la distinction visuelle `origin == LabelOrigin.system`)

### Effort estimé

3 jours

### Dépendances

- **Bloqué par PR-A** (display names système).
- Peut partiellement fonctionner sans PR-A en hardcodant les noms temporairement.

### Stratégie de test

- **Widget test** : modal affiche section system avec les bons display names.
- **Widget test** : keywords `readOnly = true` ne déclenchent pas `Label/set`.
- **Unit** : `label_controller.dart` expose la bonne liste.

### Risques upstream

- `add_label_to_email_modal.dart` : fichier UI modifié fréquemment. Surface de conflit importante.
- `label_controller.dart` : actif — plusieurs PRs upstream ajoutent des features au controller.
- Risque équatable : `emailLabels.contains(label)` sur orphan sans `id` peut casser si la couleur diverge. Guard explicite sur `keyword` pour l'égalité.

---

## PR-D : Page `AccountMenuItem.labelSettings` (deux sections : system read-only + user CRUD)

**Branche** : `feat/labels-settings-page`  
**Base** : `main` upstream

### Objectif

Créer une page Settings "Labels" absente du menu actuel, avec deux sections : system keywords (toggle show/hide par préférence locale) et user labels (CRUD via `Label/set`).

### Fichiers à créer

| Fichier | Action |
|---------|--------|
| `lib/features/manage_account/presentation/labels/label_settings_view.dart` | **Créer** — vue principale |
| `lib/features/manage_account/presentation/labels/label_settings_controller.dart` | **Créer** — controller GetX |
| `lib/features/manage_account/presentation/labels/widgets/system_label_item_widget.dart` | **Créer** — item de la section system |
| `lib/features/manage_account/presentation/labels/bindings/label_settings_bindings.dart` | **Créer** — bindings GetX |

### Fichiers à modifier

| Fichier | Modification |
|---------|-------------|
| `lib/features/manage_account/presentation/model/account_menu_item.dart` | Ajouter `labelSettings` à l'enum + `getIcon()`, `getName()` |
| `lib/features/manage_account/presentation/manage_account_dashboard_view.dart` | Câbler le nouveau menu item |
| `lib/main/routes/app_routes.dart` | Ajouter la route |
| `lib/main/localizations/app_localizations.dart` | Ajouter la clé i18n `labelSettings` |
| `assets/l10n/app_en.arb` | Ajouter `"labelSettings": "Labels"` |

### Interfaces produites

```dart
// account_menu_item.dart
AccountMenuItem.labelSettings

// label_settings_controller.dart
RxList<Label> systemLabels;
RxList<Label> userLabels;
void toggleSystemLabelVisibility(String keyword);
```

### Interfaces consommées

- `systemKeywordDisplayNames` de **PR-A**
- `LabelOrigin` de **PR-A**
- `Label/get` et `Label/set` (existants)

### Effort estimé

4 jours

### Dépendances

- **Bloqué par PR-A** (display names + origin).
- Indépendant de PR-B et PR-C.

### Stratégie de test

- **Unit** : controller expose les bonnes listes.
- **Widget test** : vue affiche les deux sections.
- **Widget test** : toggle system keyword met à jour la préférence locale.
- **Integration** : navigation depuis le menu account vers la page.

### Risques upstream

- `account_menu_item.dart` : rarement modifié — risque faible.
- `app_localizations.dart` : modifié à chaque i18n PR — rebase fréquent.
- Fichiers `.arb` : NE PAS modifier en masse. Ajouter uniquement la clé minimale.
- `app_routes.dart` : modifié à chaque nouvelle page — conflit probable.

---

## PR-E : Filtrage par system keyword dans le dropdown avancé

**Branche** : `feat/labels-search-system-keyword`  
**Base** : `main` upstream

### Objectif

Permettre de filtrer les emails par system keyword (ex: `$important`, `$junk`) depuis le dropdown avancé de recherche, qui actuellement n'expose que `labelController.labels` (user labels uniquement).

### Fichiers à modifier

| Fichier | Modification |
|---------|-------------|
| `lib/features/mailbox_dashboard/presentation/widgets/advanced_search/label_drop_down_button.dart` | Fusionner `systemLabels` synthétiques + `userLabels` dans la liste affichée |
| `lib/features/search/email/presentation/model/search_email_filter.dart` | S'assurer que `label` peut être un `Label` sans `id` (keyword-only) |
| `lib/features/mailbox_dashboard/presentation/mailbox_dashboard_controller.dart` | Exposer `allLabelsForSearch` (system + user) |

### Interfaces produites

```dart
// mailbox_dashboard_controller.dart
List<Label> get allLabelsForSearch;
```

### Interfaces consommées

- `systemKeywordDisplayNames` de **PR-A**
- `SearchEmailFilter.label` (existant) — `mappingToEmailFilterCondition` génère déjà `hasKeyword: label.keyword.value`

### Effort estimé

2 jours

### Dépendances

- **Bloqué par PR-A** (dictionnaire display names pour construire les `Label` synthétiques).
- Consomme PR-B indirectement (navigation depuis search résultats → filtre keyword).

### Stratégie de test

- **Unit** : `mappingToEmailFilterCondition` produit `hasKeyword` pour un `Label` sans `id`.
- **Widget test** : dropdown affiche system + user labels.
- **Integration** : sélection d'un system keyword → liste filtrée correctement.

### Risques upstream

- `label_drop_down_button.dart` : fichier UI modérément actif.
- `search_email_filter.dart` : risque modéré — les PRs de recherche upstream le touchent.
- `mailbox_dashboard_controller.dart` : très actif upstream. Préférer un getter simple plutôt qu'une modification profonde.

---

## PR-F : Syntaxe textuelle `label:<name>` (parser + alias system→keyword)

**Branche** : `feat/labels-text-search-alias`  
**Base** : `main` upstream

### Objectif

Permettre la saisie `label:important` ou `label:spam` dans la barre de recherche textuelle, en mappant vers un filtre `hasKeyword` via un dictionnaire d'alias.

### Fichiers à modifier

| Fichier | Modification |
|---------|-------------|
| `lib/features/search/email/presentation/search_email_utils.dart` (ou équivalent) | Ajouter parser `label:<alias>` → `SearchEmailFilter.label` |
| `model/lib/extensions/keyword_identifier_extension.dart` | Ajouter `systemKeywordAliases: Map<String, String>` (ex: `'starred': r'$flagged'`, `'spam': r'$junk'`) |
| `lib/features/search/email/presentation/search_email_controller.dart` | Brancher le parser sur la saisie textuelle |

### Interfaces produites

```dart
// keyword_identifier_extension.dart
static const Map<String, String> systemKeywordAliases; // alias → keyword RFC 8621
```

### Interfaces consommées

- `systemKeywordDisplayNames` de **PR-A** (pour dériver les alias en minuscule)
- `SearchEmailFilter.label` (existant)

### Effort estimé

3 jours

### Dépendances

- **Bloqué par PR-A** (dictionnaire display names sert de base pour les alias).
- **Bloqué par PR-E** (le filtre `hasKeyword` doit être fonctionnel depuis le dropdown avant d'être exposé textuellement).

### Stratégie de test

- **Unit** : parser reconnaît `label:starred` → `KeyWordIdentifier('$flagged')`.
- **Unit** : alias case-insensitive (`label:SPAM` → `$junk`).
- **Unit** : alias i18n non supporté → fallback keyword brut (avertissement dans les logs).
- **Integration** : saisie `label:important` → emails filtrés par `$important`.

### Risques upstream

- `search_email_controller.dart` : très actif — rebase quasi certain.
- Fragilité linguistique : les alias sont en anglais uniquement ; une saisie en français (`label:important` fonctionne mais `label:favori` non). Documenter cette limitation.

---

## PR-G : Tests + stabilisation + intégration cross-cutting

**Branche** : `feat/labels-integration-tests`  
**Base** : `main` upstream

### Objectif

Tests d'intégration end-to-end couvrant les scénarios de coexistence, stabilisation des guards contre les crashs (id nul, keyword nul), documentation.

### Fichiers à créer/modifier

| Fichier | Action |
|---------|--------|
| `integration_test/labels/label_coexistence_test.dart` | **Créer** — scénarios e2e |
| `lib/features/email/presentation/extensions/presentation_email_extension.dart` | Guard anti-collision nom (section 6 de l'étude) |
| `lib/features/mailbox/presentation/model/presentation_label_mailbox.dart` | Guard `label.id != null` avant `.initial()` |
| Tous les fichiers widget touchés | Audit `label.id!` → guard ou null-safe |

### Effort estimé

2–3 jours

### Dépendances

- **Bloqué par toutes les autres PRs** — à merger en dernier.

### Stratégie de test

- **Integration** : email avec keyword `$important` + user label "Important" → pas de double chip.
- **Integration** : clic sur chip orphan sans `id` → pas de crash.
- **Integration** : recherche textuelle `label:starred` → filtre correct.

### Risques upstream

- Les fichiers d'integration test ne sont pas modifiés par upstream — risque faible.
- Guards dans `presentation_label_mailbox.dart` : fichier peu modifié — risque faible.

---

## Tableau récapitulatif

| PR | Branche | Effort | Bloqué par | Débloque |
|----|---------|--------|-----------|---------|
| PR-A | `feat/labels-origin-enum` | 1j | — | B, C, D, E, F |
| PR-B | `feat/labels-clickable-chips` | 2j | A (soft) | G |
| PR-C | `feat/labels-add-modal-system` | 3j | A | G |
| PR-D | `feat/labels-settings-page` | 4j | A | G |
| PR-E | `feat/labels-search-system-keyword` | 2j | A | F, G |
| PR-F | `feat/labels-text-search-alias` | 3j | A, E | G |
| PR-G | `feat/labels-integration-tests` | 2-3j | All | — |

**Total estimé : 17–18 jours**

---

## Points d'attention transversaux

1. **Guard `label.id != null`** : avant tout appel à `PresentationLabelMailbox.initial(label)`. À ajouter dans PR-B et auditer dans PR-G.
2. **Équatable sur les Labels synthétiques** : les comparaisons `emailLabels.contains(label)` s'appuient sur `Equatable.props = [id, keyword, displayName, color, description, readOnly]`. Les Labels synthétiques (orphan/system) n'ont pas d'`id`, l'égalité tombe sur `keyword`. Toute divergence de `color` ou `displayName` entre deux instances du même orphan casse la détection. Centraliser la synthèse dans une factory.
3. **`$important` hors `systemKeywords`** : délibéré dans la PR #4756 (orphan coloré). Le dictionnaire de PR-A doit inclure `$important` → "Important" pour un display name propre, mais il reste traité comme orphan (pas ajouté à `systemKeywords`).
4. **Fichiers `.arb` i18n** : ne modifier que les clés strictement nécessaires, une par PR. Jamais de modification en masse.
5. **Pas de `--no-verify`, pas de push sur `upstream`** : uniquement `origin/*`.
