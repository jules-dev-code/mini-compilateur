# Mini-compilateur

*Conception et implémentation d'un mini-compilateur pour l'analyse lexicale, syntaxique et sémantique d'un langage algorithmique.*

# 1. Présentation du projet

Ce projet consiste à concevoir et à développer un mini-compilateur pédagogique capable d'analyser des programmes écrits dans un langage algorithmique simplifié.

Il permet de détecter les erreurs présentes dans un programme source, de vérifier sa structure et sa cohérence, puis de présenter les résultats dans une interface web interactive.

Le compilateur repose sur trois phases principales : l'analyse lexicale, l'analyse syntaxique et l'analyse sémantique.

Une application web développée avec Flask permet à l'utilisateur de saisir du code, de charger des programmes de test, de lancer les analyses et de télécharger un rapport PDF.

# 2. Fonctionnalités principales

Le mini-compilateur propose les fonctionnalités suivantes :

- *Analyse lexicale :* reconnaissance des mots-clés, identificateurs, opérateurs et autres unités lexicales.
- *Analyse syntaxique :* vérification de la conformité du programme aux règles grammaticales du langage.
- *Analyse sémantique :* vérification de la cohérence des déclarations et de l'utilisation des identificateurs.
- *Détection des erreurs :* affichage des erreurs détectées pendant les différentes phases d'analyse.
- *Affichage des tokens :* présentation des unités lexicales reconnues.
- *Table des symboles :* gestion et affichage des informations relatives aux identificateurs.
- *Grammaire du langage :* consultation des terminaux, non-terminaux et règles de production.
- *Programmes de test :* chargement de programmes valides et invalides.
- *Interface interactive :* saisie et édition du code avec coloration syntaxique.
- *Rapport PDF :* génération et téléchargement d'un compte rendu des analyses.

# 3. Technologies utilisées

| Technologie | Rôle dans le projet |
|---|---|
| C | Implémentation du compilateur |
| Flex | Génération de l'analyseur lexical |
| Bison | Génération de l'analyseur syntaxique |
| Python | Développement du serveur web |
| Flask | Gestion des requêtes et communication avec le compilateur |
| HTML | Structure de l'interface |
| CSS | Mise en forme de l'interface |
| JavaScript | Interactions et traitement des résultats |
| CodeMirror | Éditeur de code avec coloration syntaxique |
| ReportLab | Génération des rapports PDF |
| Make | Automatisation de la compilation |

# 4. Architecture du projet

Le projet est organisé de la manière suivante :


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

# Description des principaux fichiers

- `app.py` : application Flask qui assure la communication entre l'interface web et le compilateur.
- `Makefile` : contient les commandes nécessaires à la compilation du projet.
- `compilateur.exe` : exécutable du mini-compilateur.
- `lexer.l` : définition des règles de l'analyse lexicale.
- `parser.y` : définition de la grammaire et des règles d'analyse syntaxique.
- `symbol_table.c` : gestion de la table des symboles.
- `tests/valides/` : programmes de test valides.
- `tests/invalides/` : programmes de test contenant des erreurs.
- `index.html` : structure de l'interface web.
- `style.css` : présentation graphique de l'application.
- `script.js` : gestion des interactions avec l'utilisateur.

# 5. Installation et configuration

# 5.1. Prérequis

Pour installer et exécuter le projet, les outils suivants sont nécessaires :

- Windows 10 ou supérieur.
- MSYS2 avec l'environnement UCRT64.
- GCC.
- Flex.
- Bison.
- Make.
- Python 3.
- Flask.
- ReportLab.

# 5.2. Installation des dépendances Python

Ouvrir PowerShell et exécuter :

py -m pip install flask reportlab

# 5.3. Compilation du mini-compilateur

Ouvrir le terminal MSYS2 UCRT64 et accéder au dossier du projet.

Exécuter ensuite :

make clean
make

Cette opération compile les sources du projet et génère l'exécutable `compilateur.exe`.

# 6. Lancement de l'application

Ouvrir PowerShell dans le dossier principal du projet et exécuter :

py app.py


Lorsque le serveur est démarré, ouvrir un navigateur web et accéder à l'adresse suivante :

http://127.0.0.1:5000


L'interface du mini-compilateur est alors accessible.

Pour arrêter le serveur, utiliser la combinaison de touches `Ctrl + C` dans PowerShell.

# 7. Déroulement d'une analyse

Le fonctionnement général de l'application suit les étapes suivantes :

1. L'utilisateur saisit un programme algorithmique dans l'éditeur ou charge un fichier de test.
2. Il lance l'analyse du programme.
3. L'application transmet le code source au compilateur.
4. Le compilateur effectue les analyses lexicale, syntaxique et sémantique.
5. Les résultats, les erreurs éventuelles, les tokens et la table des symboles sont récupérés.
6. L'interface affiche les résultats à l'utilisateur.
7. Un rapport PDF peut être généré et téléchargé.

# 8. Tests et validation

Le projet dispose de *15 programmes de test*, répartis en deux catégories :

| Catégorie | Nombre de programmes | Objectif |
|---|---:|---|
| Programmes valides | 5 | Vérifier les programmes conformes aux règles du langage |
| Programmes invalides | 10 | Vérifier la détection des erreurs |
| *Total* | **15** | *Validation du comportement du compilateur* |

Ces programmes permettent de vérifier le fonctionnement des différentes phases d'analyse et la capacité du compilateur à reconnaître les erreurs.

# 9. Génération du rapport PDF

Après l'analyse d'un programme, l'utilisateur peut générer et télécharger un rapport PDF.

Ce document présente notamment :

- Le code source analysé.
- Les résultats des analyses lexicale, syntaxique et sémantique.
- Les messages et diagnostics.
- Les informations de la table des symboles.
- La date de génération du rapport.

# 10. Objectifs pédagogiques

Ce projet permet de mettre en pratique plusieurs notions fondamentales de l'informatique et de la compilation :

- La reconnaissance des unités lexicales.
- La définition et l'utilisation d'une grammaire.
- L'analyse syntaxique d'un langage.
- Le contrôle de la cohérence sémantique.
- La gestion d'une table des symboles.
- L'intégration d'un programme C dans une application web.
- La génération de rapports PDF.

# 11. Limites du projet

Le mini-compilateur réalise actuellement les analyses lexicale, syntaxique et sémantique des programmes sources.

Il permet également de détecter et de présenter les erreurs, mais ne réalise pas encore de génération de code intermédiaire ou de code machine.

# 12. Auteur

Projet réalisé par le Groupe 8 dans le cadre d'un travail pratique sur la conception et l'implémentation d'un mini-compilateur.

*Domaine :* Informatique — Compilation  
*Projet :* Mini-compilateur INF325