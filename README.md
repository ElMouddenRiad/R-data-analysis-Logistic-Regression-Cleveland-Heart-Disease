# Cleveland Heart Disease - Logistic Regression Analysis

Projet academique realise en 2024 dans le cadre du module **Analyse de donnees** (Licence Genie Logiciel).

Ce depot presente une version nettoyee et professionnelle du projet pour portfolio GitHub, candidature et CV.

## Objectif

Analyser le jeu de donnees Cleveland Heart Disease afin de:

- comprendre les facteurs associes a la presence d'une maladie cardiaque,
- construire un modele predictif base sur la regression logistique,
- evaluer la performance statistique et predictive du modele.

## Donnees

- Source: Cleveland Heart Disease Dataset (version Kaggle)
- Fichier: `heart_cleveland_upload.csv`
- Taille observee: 297 lignes (hors en-tete), 14 variables
- Variable cible: `condition` (`0` = pas de maladie, `1` = maladie)

## Methodologie

Le script `ProjetCardiaque.R` suit les etapes suivantes:

1. Chargement et verification des donnees
2. Statistiques descriptives et gestion des valeurs manquantes
3. Analyse univariable (distributions et visualisations)
4. Tests statistiques
   - ANOVA exploratoire
   - tests de Wald sur coefficients logistiques
   - test de rapport de vraisemblance (Khi-deux global)
   - test partiel (interaction `age:sex`) via LR et Wald generalise
5. Selection descendante **sans utiliser `step()`** (fonction manuelle)
6. Modelisation finale et evaluation
   - matrice de confusion
   - AUC / courbe ROC
   - test de Hosmer-Lemeshow
7. Export des resultats (`results/`)

## Structure du projet

```text
.
|-- heart_cleveland_upload.csv
|-- ProjetCardiaque.R
|-- README.md
`-- .gitignore
```

## Prerequis

R (>= 4.1 recommande) et packages:

- `dplyr`
- `ggplot2`
- `tidyr`
- `car`
- `lmtest`
- `ResourceSelection`
- `pROC`
- `caret`

Installation rapide:

```r
install.packages(c(
  "dplyr", "ggplot2", "tidyr", "car", "lmtest",
  "ResourceSelection", "pROC", "caret"
))
```

## Execution

Depuis la racine du depot:

```r
source("ProjetCardiaque.R")
```

Le script genere automatiquement:

- `results/model_summary.txt`
- `results/descriptive_summary.txt`
- `results/wald_table.csv`
- `results/confusion_matrix.csv`
- `results/session_info.txt`
- `results/plots/*.png`

## Resultats attendus

Le projet permet d'identifier les variables les plus informatives pour predire la maladie cardiaque, tout en fournissant des indicateurs standards de qualite de modele (AUC, calibration, classification).

## Limites

- Dataset de taille moderee et potentiellement biaise selon l'echantillonnage d'origine.
- Evaluation effectuee sur l'echantillon disponible (pas de validation externe dans cette version).

## Contexte academique

Ce travail est une relecture professionnelle d'un projet universitaire 2024. Les objectifs pedagogiques initiaux (analyse descriptive, tests statistiques, regression logistique, selection descendante) sont conserves.

## Auteurs

- BENNOUNA Yahya
- ELMOUDDEN Riad

## Licence

Ce projet est publie sous licence MIT. Voir `LICENSE`.
