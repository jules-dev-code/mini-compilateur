# Mini-Compilateur INF325 — Projet 4 : Fonctions et procédures

Ce dépôt contient l'implémentation du **Projet 4 (Fonctions et procédures)** du module *Langages Formels et Compilation* (INF325), réalisé avec **Flex**, **GNU Bison** et **C**.

## Organisation du dépôt

- `src/lexer.l` : analyseur lexical (mots-clés, identifiants, constantes, opérateurs, comptage des lignes, signalement des caractères interdits).
- `src/parser.y` : grammaire et analyseur syntaxique/sémantique (portées, signatures, appels, retours).
- `src/symbol_table.h` et `src/symbol_table.c` : table des symboles avec gestion des portées et signatures de fonctions/procédures.
- `tests/valides/` : algorithmes valides (`.algo`).
- `tests/invalides/` : algorithmes invalides couvrant erreurs lexicales, syntaxiques et sémantiques (`.algo`).
- `docs/grammaire.txt` : grammaire formelle $G = (N, T, P, S)$, règles de priorité et documentation des conflits.
- `docs/rapport.pdf` : rapport du projet.
- `Makefile` : automatisation de la génération et de la compilation.

## Compilation et exécution

Prérequis : `flex`, `bison`, `gcc`, `make`.

```bash
make
./compilateur < tests/valides/gestion_notes.algo
```

Pour tester le mode démonstration lexicale (Semaine 1) :

```bash
make lex_demo
./lex_demo < tests/valides/gestion_notes.algo
```

Pour exécuter toute la batterie de tests :

```bash
make test
```
