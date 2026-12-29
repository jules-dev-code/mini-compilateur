 %code requires {
#include "symbol_table.h"
} %{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "symbol_table.h"

extern int yylex(void);
extern int yylineno;
extern FILE *yyin;

int lexical_errors = 0;
int syntax_errors = 0;
int semantic_errors = 0;
int lex_demo_mode = 0;

static char temp_names[128][MAX_NAME_LEN];
static int temp_name_count = 0;

static ParamInfo temp_params[MAX_PARAMS];
static int temp_param_count = 0;

static DataType arg_types[MAX_PARAMS];
static int arg_count = 0;

static void sem_error(int ligne, const char *cause) {
    semantic_errors++;
    fprintf(stderr, "Ligne %d: Erreur semantique - %s\n", ligne, cause);
}

static void reset_temp_names(void) {
    temp_name_count = 0;
}

static void add_temp_name(const char *name) {
    if (temp_name_count < 128) {
        snprintf(temp_names[temp_name_count], MAX_NAME_LEN, "%s", name);
        temp_name_count++;
    }
}

static void reset_params(void) {
    temp_param_count = 0;
}

static void add_param(const char *nom, DataType type, int ligne) {
    for (int i = 0; i < temp_param_count; i++) {
        if (strcmp(temp_params[i].nom, nom) == 0) {
            char msg[256];
            snprintf(msg, sizeof(msg), "parametre '%s' declare plusieurs fois dans la meme signature", nom);
            sem_error(ligne, msg);
            return;
        }
    }
    if (temp_param_count < MAX_PARAMS) {
        snprintf(temp_params[temp_param_count].nom, MAX_NAME_LEN, "%s", nom);
        temp_params[temp_param_count].type = type;
        temp_param_count++;
    }
}

static void reset_args(void) {
    arg_count = 0;
}

static void add_arg(DataType t) {
    if (arg_count < MAX_PARAMS) {
        arg_types[arg_count++] = t;
    }
}

static void check_subprogram_call(const char *nom, int ligne) {
    SymbolEntry *sym = symtab_lookup(nom);
    char msg[512];
    if (!sym) {
        snprintf(msg, sizeof(msg), "appel a un sous-programme '%s' non declare", nom);
        sem_error(ligne, msg);
        reset_args();
        return;
    }
    if (sym->kind != SYM_FONCTION && sym->kind != SYM_PROCEDURE) {
        snprintf(msg, sizeof(msg), "'%s' n'est ni une fonction ni une procedure", nom);
        sem_error(ligne, msg);
        reset_args();
        return;
    }
    if (arg_count != sym->param_count) {
        snprintf(msg, sizeof(msg),
                 "appel incorrect de %s : %d argument(s) attendu(s), %d recu(s)",
                 nom, sym->param_count, arg_count);
        sem_error(ligne, msg);
        reset_args();
        return;
    }
    for (int i = 0; i < arg_count; i++) {
        if (!is_assignable(sym->params[i].type, arg_types[i])) {
            snprintf(msg, sizeof(msg),
                     "argument %d de '%s' incompatible : attendu %s, recu %s",
                     i + 1, nom, type_to_str(sym->params[i].type), type_to_str(arg_types[i]));
            sem_error(ligne, msg);
        }
    }
    reset_args();
}

void yyerror(const char *s) {
    syntax_errors++;
    fprintf(stderr, "Ligne %d: Erreur syntaxique - %s\n", yylineno, s);
}
%}

%union {
    int entier;
    double reel;
    char *chaine;
    DataType dtype;
}

%token ALGORITHME VARIABLES DEBUT FIN
%token FONCTION FIN_FONCTION PROCEDURE FIN_PROCEDURE RETOURNER
%token TOK_TYPE_ENTIER TOK_TYPE_REEL LIRE ECRIRE
%token ET OU NON

%token <entier> ENTIER
%token <reel> REEL
%token <chaine> CHAINE IDENTIFIANT

%token AFFECTATION INF_EGAL SUP_EGAL DIFF INF SUP EGAL
%token PLUS MOINS MULT DIV
%token DEUX_POINTS VIRGULE POINT_VIRGULE PAR_OUVRANTE PAR_FERMANTE

%type <dtype> type_simple expr expr_arith terme facteur appel_fonction

%left OU
%left ET
%right NON
%nonassoc INF SUP INF_EGAL SUP_EGAL EGAL DIFF
%left PLUS MOINS
%left MULT DIV
%right UMINUS

%start programme

%%
programme
    : ALGORITHME IDENTIFIANT sous_programmes_opt bloc_variables_opt bloc_principal
    ;

sous_programmes_opt
    : /* vide */
    | sous_programmes_opt sous_programme
    ;

sous_programme
    : declaration_fonction
    | declaration_procedure
    ;

declaration_fonction
    : FONCTION IDENTIFIANT PAR_OUVRANTE liste_params_opt PAR_FERMANTE DEUX_POINTS type_simple
      {
          if (!symtab_insert_subprogram($2, SYM_FONCTION, $7, temp_param_count, temp_params, yylineno)) {
              char msg[256];
              snprintf(msg, sizeof(msg), "fonction '%s' deja declaree", $2);
              sem_error(yylineno, msg);
          }
          scope_push($2, SYM_FONCTION, $7);
          for (int i = 0; i < temp_param_count; i++) {
              if (!symtab_insert_var(temp_params[i].nom, SYM_PARAMETRE, temp_params[i].type, yylineno)) {
                  char msg[256];
                  snprintf(msg, sizeof(msg), "parametre '%s' duplique", temp_params[i].nom);
                  sem_error(yylineno, msg);
              }
          }
      }
      bloc_variables_opt DEBUT liste_instructions_opt FIN_FONCTION
      {
          scope_pop();
          free($2);
      }
    ;

declaration_procedure
    : PROCEDURE IDENTIFIANT PAR_OUVRANTE liste_params_opt PAR_FERMANTE
      {
          if (!symtab_insert_subprogram($2, SYM_PROCEDURE, TYPE_VOID, temp_param_count, temp_params, yylineno)) {
              char msg[256];
              snprintf(msg, sizeof(msg), "procedure '%s' deja declaree", $2);
              sem_error(yylineno, msg);
          }
          scope_push($2, SYM_PROCEDURE, TYPE_VOID);
          for (int i = 0; i < temp_param_count; i++) {
              if (!symtab_insert_var(temp_params[i].nom, SYM_PARAMETRE, temp_params[i].type, yylineno)) {
                  char msg[256];
                  snprintf(msg, sizeof(msg), "parametre '%s' duplique", temp_params[i].nom);
                  sem_error(yylineno, msg);
              }
          }
      }
      bloc_variables_opt DEBUT liste_instructions_opt FIN_PROCEDURE
      {
          scope_pop();
          free($2);
      }
    ;

liste_params_opt
    : { reset_params(); }
    | liste_params
    ;

liste_params
    : { reset_params(); } param_item
    | liste_params VIRGULE param_item
    ;

param_item
    : IDENTIFIANT DEUX_POINTS type_simple
      {
          add_param($1, $3, yylineno);
          free($1);
      }
    | IDENTIFIANT
      {
          char msg[256];
          snprintf(msg, sizeof(msg), "parametre '%s' sans type explicite interdit", $1);
          sem_error(yylineno, msg);
          add_param($1, TYPE_INCONNU, yylineno);
          free($1);
      }
    ;

bloc_variables_opt
    : /* vide */
    | VARIABLES liste_declarations
    ;

liste_declarations
    : /* vide */
    | liste_declarations declaration_ligne
    ;

declaration_ligne
    : liste_ident DEUX_POINTS type_simple POINT_VIRGULE
      {
          for (int i = 0; i < temp_name_count; i++) {
              if (!symtab_insert_var(temp_names[i], SYM_VARIABLE, $3, yylineno)) {
                  char msg[256];
                  snprintf(msg, sizeof(msg), "double declaration de '%s'", temp_names[i]);
                  sem_error(yylineno, msg);
              }
          }
          reset_temp_names();
      }
    ;

liste_ident
    : { reset_temp_names(); } IDENTIFIANT
      {
          add_temp_name($2);
          free($2);
      }
    | liste_ident VIRGULE IDENTIFIANT
      {
          add_temp_name($3);
          free($3);
      }
    ;

type_simple
    : TOK_TYPE_ENTIER { $$ = TYPE_ENTIER; }
    | TOK_TYPE_REEL { $$ = TYPE_REEL; }
    ;

bloc_principal
    : DEBUT liste_instructions_opt FIN
    ;

liste_instructions_opt
    : /* vide */
    | liste_instructions_opt instruction
    ;

instruction
    : affectation POINT_VIRGULE
    | lecture POINT_VIRGULE
    | ecriture POINT_VIRGULE
    | appel_procedure_stmt POINT_VIRGULE
    | retour POINT_VIRGULE
    ;

affectation
    : IDENTIFIANT AFFECTATION expr
      {
          SymbolEntry *sym = symtab_lookup($1);
          if (!sym) {
              char msg[256];
              snprintf(msg, sizeof(msg), "variable '%s' non declaree", $1);
              sem_error(yylineno, msg);
          } else if (sym->kind == SYM_FONCTION || sym->kind == SYM_PROCEDURE) {
              char msg[256];
              snprintf(msg, sizeof(msg), "affectation impossible vers un sous-programme '%s'", $1);
              sem_error(yylineno, msg);
          } else if (!is_assignable(sym->type, $3)) {
              char msg[512];
              snprintf(msg, sizeof(msg),
                       "affectation incompatible sur '%s' (%s <- %s)",
                       $1, type_to_str(sym->type), type_to_str($3));
              sem_error(yylineno, msg);
          }
          free($1);
      }
    ;

lecture
    : LIRE PAR_OUVRANTE IDENTIFIANT PAR_FERMANTE
      {
          SymbolEntry *sym = symtab_lookup($3);
          if (!sym) {
              char msg[256];
              snprintf(msg, sizeof(msg), "variable '%s' non declaree dans Lire", $3);
              sem_error(yylineno, msg);
          }
          free($3);
      }
    ;

ecriture
    : ECRIRE PAR_OUVRANTE expr PAR_FERMANTE
      {
          (void)$3;
      }
    | ECRIRE PAR_OUVRANTE CHAINE PAR_FERMANTE
      {
          free($3);
      }
    ;

appel_procedure_stmt
    : IDENTIFIANT PAR_OUVRANTE liste_args_opt PAR_FERMANTE
      {
          SymbolEntry *sym = symtab_lookup($1);
          if (sym && sym->kind == SYM_FONCTION) {
              /* Appel de fonction comme instruction : verifier signature */
              check_subprogram_call($1, yylineno);
          } else {
              check_subprogram_call($1, yylineno);
          }
          free($1);
      }
    ;

retour
    : RETOURNER expr
      {
          ScopeNode *sc = scope_current();
          if (!sc || strcmp(sc->name, "global") == 0) {
              sem_error(yylineno, "instruction Retourner interdite hors d'un sous-programme");
          } else if (sc->kind == SYM_PROCEDURE) {
              sem_error(yylineno, "interdiction de Retourner une valeur dans une procedure");
          } else if (sc->kind == SYM_FONCTION) {
              if (!is_assignable(sc->return_type, $2)) {
                  char msg[512];
                  snprintf(msg, sizeof(msg),
                           "type de retour incompatible dans la fonction '%s' : attendu %s, recu %s",
                           sc->name, type_to_str(sc->return_type), type_to_str($2));
                  sem_error(yylineno, msg);
              }
          }
      }
    | RETOURNER
      {
          ScopeNode *sc = scope_current();
          if (!sc || strcmp(sc->name, "global") == 0) {
              sem_error(yylineno, "instruction Retourner interdite hors d'un sous-programme");
          } else if (sc->kind == SYM_FONCTION) {
              char msg[256];
              snprintf(msg, sizeof(msg),
                       "la fonction '%s' doit retourner une valeur de type %s",
                       sc->name, type_to_str(sc->return_type));
              sem_error(yylineno, msg);
          }
      }
    ;

liste_args_opt
    : { reset_args(); }
    | liste_args
    ;

liste_args
    : { reset_args(); } expr { add_arg($2); }
    | liste_args VIRGULE expr { add_arg($3); }
    ;

expr
    : expr_arith { $$ = $1; }
    | expr ET expr { $$ = TYPE_BOOLEEN; }
    | expr OU expr { $$ = TYPE_BOOLEEN; }
    | NON expr { $$ = TYPE_BOOLEEN; }
    | expr_arith INF expr_arith { $$ = TYPE_BOOLEEN; }
    | expr_arith SUP expr_arith { $$ = TYPE_BOOLEEN; }
    | expr_arith INF_EGAL expr_arith { $$ = TYPE_BOOLEEN; }
    | expr_arith SUP_EGAL expr_arith { $$ = TYPE_BOOLEEN; }
    | expr_arith EGAL expr_arith { $$ = TYPE_BOOLEEN; }
    | expr_arith DIFF expr_arith { $$ = TYPE_BOOLEEN; }
    ;

expr_arith
    : terme { $$ = $1; }
    | expr_arith PLUS terme
      {
          int ok = 0;
          $$ = promote_numeric_type($1, $3, &ok);
          if (!ok && $1 != TYPE_INCONNU && $3 != TYPE_INCONNU) {
              sem_error(yylineno, "operandes incompatibles pour '+'");
          }
      }
    | expr_arith MOINS terme
      {
          int ok = 0;
          $$ = promote_numeric_type($1, $3, &ok);
          if (!ok && $1 != TYPE_INCONNU && $3 != TYPE_INCONNU) {
              sem_error(yylineno, "operandes incompatibles pour '-'");
          }
      }
    ;

terme
    : facteur { $$ = $1; }
    | terme MULT facteur
      {
          int ok = 0;
          $$ = promote_numeric_type($1, $3, &ok);
          if (!ok && $1 != TYPE_INCONNU && $3 != TYPE_INCONNU) {
              sem_error(yylineno, "operandes incompatibles pour '*'");
          }
      }
    | terme DIV facteur
      {
          int ok = 0;
          promote_numeric_type($1, $3, &ok);
          if (!ok && $1 != TYPE_INCONNU && $3 != TYPE_INCONNU) {
              sem_error(yylineno, "operandes incompatibles pour '/'");
              $$ = TYPE_INCONNU;
          } else {
              $$ = TYPE_REEL;
          }
      }
    ;

facteur
    : ENTIER { $$ = TYPE_ENTIER; }
    | REEL { $$ = TYPE_REEL; }
    | IDENTIFIANT
      {
          SymbolEntry *sym = symtab_lookup($1);
          if (!sym) {
              char msg[256];
              snprintf(msg, sizeof(msg), "identifiant '%s' non declare", $1);
              sem_error(yylineno, msg);
              $$ = TYPE_INCONNU;
          } else {
              $$ = sym->type;
          }
          free($1);
      }
    | appel_fonction { $$ = $1; }
    | PAR_OUVRANTE expr PAR_FERMANTE { $$ = $2; }
    | MOINS facteur %prec UMINUS { $$ = $2; }
    ;

appel_fonction
    : IDENTIFIANT PAR_OUVRANTE liste_args_opt PAR_FERMANTE
      {
          SymbolEntry *sym = symtab_lookup($1);
          if (!sym) {
              char msg[256];
              snprintf(msg, sizeof(msg), "fonction '%s' non declaree", $1);
              sem_error(yylineno, msg);
              $$ = TYPE_INCONNU;
          } else if (sym->kind == SYM_PROCEDURE) {
              char msg[256];
              snprintf(msg, sizeof(msg), "la procedure '%s' ne retourne aucune valeur dans une expression", $1);
              sem_error(yylineno, msg);
              $$ = TYPE_INCONNU;
          } else {
              $$ = sym->type;
          }
          check_subprogram_call($1, yylineno);
          free($1);
      }
    ;

%%

int main(void) {
    if (getenv("COMPILER_SHOW_TOKENS") != NULL) {
    lex_demo_mode = 1;
}

    symtab_init();
    yyparse();

    printf("Analyse lexicale : %s\n", lexical_errors == 0 ? "OK" : "ECHEC");
    printf("Analyse syntaxique : %s\n", syntax_errors == 0 ? "OK" : "ECHEC");
    printf("Analyse semantique : %s\n", semantic_errors == 0 ? "OK" : "ECHEC");

    if (lexical_errors > 0 || syntax_errors > 0 || semantic_errors > 0) {
        printf("ALGORITHME INVALIDE\n");
        symtab_free();
        return 1;
    }

    symtab_print();
    printf("ALGORITHME VALIDE\n");
    symtab_free();
    return 0;
}
