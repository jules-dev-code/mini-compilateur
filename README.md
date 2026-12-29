# Mini-compilateur

**Un mini-compilateur pour l'analyse lexicale, syntaxique et sémantique d'un langage algorithmique.**

Ce projet a pour objectif de concevoir un compilateur pédagogique capable d'analyser des programmes écrits dans un langage algorithmique simplifié, de détecter les erreurs et de présenter les résultats de l'analyse dans une interface web.

## Présentation

Le mini-compilateur permet de vérifier la structure et la cohérence de programmes algorithmiques à travers trois étapes principales :

- **Analyse lexicale :** identification des mots-clés, identificateurs, opérateurs et autres unités lexicales.
- **Analyse syntaxique :** vérification du respect des règles grammaticales du langage.
- **Analyse sémantique :** vérification de la cohérence des déclarations et des utilisations des identificateurs.

Une interface web développée avec Flask permet d'interagir avec le compilateur et de consulter les résultats.

## Fonctionnalités

- Analyse lexicale, syntaxique et sémantique.
- Détection et affichage des erreurs.
- Affichage des tokens reconnus.
- Présentation des terminaux, non-terminaux et règles de production de la grammaire.
- Gestion et affichage de la table des symboles.
- Chargement de programmes de test valides et invalides.
- Affichage visuel des résultats de chaque analyse.
- Génération et téléchargement d'un rapport PDF.

## Technologies utilisées

| Technologie | Utilisation |
|---|---|
| C | Implémentation du compilateur |
| Flex | Analyse lexicale |
| Bison | Analyse syntaxique |
| Flask | Serveur web |
| HTML | Structure de l'interface |
| CSS | Mise en forme |
| JavaScript | Interactions avec l'interface |
| ReportLab | Génération des rapports PDF |
| Make | Compilation du projet |

## Structure du projet

```text
mini-compilateur/
├── app.py
├── Makefile
├── compilateur.exe
├── src/
│   ├── lexer.l
│   ├── parser.y
│   └── symbol_table.c
├── tests/
│   ├── valides/
│   └── invalides/
└── web/
    ├── templates/
    │   └── index.html
    └── static/
        ├── style.css
        └── script.js
```

## Installation et configuration

### Prérequis

- Windows 10 ou supérieur
- MSYS2 avec l'environnement UCRT64
- GCC
- Flex
- Bison
- Make
- Python 3
- Flask
- ReportLab

### Installation des dépendances Python

Dans PowerShell :

```bash
py -m pip install flask reportlab
```

### Compilation du compilateur

Ouvrir le terminal MSYS2 UCRT64, accéder au dossier du projet puis exécuter :

```bash
make clean
make
```

Cette commande génère l'exécutable `compilateur.exe`.

## Lancement de l'application

Dans PowerShell, depuis le dossier du projet :

```bash
py app.py
```

Ouvrir ensuite le navigateur à l'adresse :

```text
http://127.0.0.1:5000
```

## Tests

Le projet contient deux catégories de programmes de test :

- `tests/valides/` : programmes respectant les règles du langage.
- `tests/invalides/` : programmes contenant différentes erreurs à détecter.

Ces fichiers permettent de vérifier le comportement du compilateur et la fiabilité des analyses.

## Rapport PDF

Après l'analyse d'un programme, l'utilisateur peut télécharger un rapport PDF contenant notamment :

- Le code source analysé.
- Les résultats des analyses.
- Les messages et diagnostics.
- Les informations de la table des symboles.

## Objectif pédagogique

Ce projet permet de mettre en pratique les concepts fondamentaux de la compilation, notamment la reconnaissance lexicale, l'analyse grammaticale, le contrôle sémantique et la gestion d'une table des symboles.

**Note :** ce projet réalise les analyses du programme source. Il ne comprend pas, à ce stade, de génération de code machine.

## Auteur

Projet réalisé dans le cadre d'un travail pratique sur la conception et l'implémentation d'un mini-compilateur.
