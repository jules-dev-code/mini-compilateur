%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

extern int yylineno;
extern int lexical_errors;
extern int lex_demo_mode;

#ifdef PARSER_H
#include "parser.tab.h"
#endif

static void emit_token(const char *name, const char *lexeme) {
    if (lex_demo_mode) {
        printf("Ligne %d: %s(%s)\n", yylineno, name, lexeme);
    }
}

static void report_lex_error(const char *cause, const char *lexeme) {
    lexical_errors++;
    fprintf(stderr, "Ligne %d: Erreur lexicale - %s ('%s')\n", yylineno, cause, lexeme);
}
%}

%option noyywrap
%option yylineno

LETTRE      [a-zA-Z_]
CHIFFRE     [0-9]
IDENT       {LETTRE}({LETTRE}|{CHIFFRE})*
ENTIER_LIT  {CHIFFRE}+
REEL_LIT    {CHIFFRE}+\.{CHIFFRE}+
CHAINE_LIT  \"[^"\n]*\"
ESPACE      [ \t\r]+

%%

{ESPACE}            { /* Ignorer espaces et tabulations */ }
\n                  { /* Comptage automatique via yylineno */ }
"//".*              { /* Commentaire sur une ligne */ }

"Algorithme"        { emit_token("ALGORITHME", yytext);
#ifdef PARSER_H
                      return ALGORITHME;
#endif
                    }
"Variables"         { emit_token("VARIABLES", yytext);
#ifdef PARSER_H
                      return VARIABLES;
#endif
                    }
"Debut"             { emit_token("DEBUT", yytext);
#ifdef PARSER_H
                      return DEBUT;
#endif
                    }
"Fin"               { emit_token("FIN", yytext);
#ifdef PARSER_H
                      return FIN;
#endif
                    }
"Fonction"          { emit_token("FONCTION", yytext);
#ifdef PARSER_H
                      return FONCTION;
#endif
                    }
"FinFonction"       { emit_token("FIN_FONCTION", yytext);
#ifdef PARSER_H
                      return FIN_FONCTION;
#endif
                    }
"Procedure"         { emit_token("PROCEDURE", yytext);
#ifdef PARSER_H
                      return PROCEDURE;
#endif
                    }
"FinProcedure"      { emit_token("FIN_PROCEDURE", yytext);
#ifdef PARSER_H
                      return FIN_PROCEDURE;
#endif
                    }
"Retourner"         { emit_token("RETOURNER", yytext);
#ifdef PARSER_H
                      return RETOURNER;
#endif
                    }
"Entier"            { emit_token("TYPE_ENTIER", yytext);
#ifdef PARSER_H
                      return TOK_TYPE_ENTIER;
#endif
                    }
"Reel"              { emit_token("TYPE_REEL", yytext);
#ifdef PARSER_H
                      return TOK_TYPE_REEL;
#endif
                    }
"Lire"              { emit_token("LIRE", yytext);
#ifdef PARSER_H
                      return LIRE;
#endif
                    }
"Ecrire"            { emit_token("ECRIRE", yytext);
#ifdef PARSER_H
                      return ECRIRE;
#endif
                    }
"ET"                { emit_token("ET", yytext);
#ifdef PARSER_H
                      return ET;
#endif
                    }
"OU"                { emit_token("OU", yytext);
#ifdef PARSER_H
                      return OU;
#endif
                    }
"NON"               { emit_token("NON", yytext);
#ifdef PARSER_H
                      return NON;
#endif
                    }

{REEL_LIT}          { emit_token("REEL", yytext);
#ifdef PARSER_H
                      yylval.reel = atof(yytext);
                      return REEL;
#endif
                    }
{ENTIER_LIT}        { emit_token("ENTIER", yytext);
#ifdef PARSER_H
                      yylval.entier = atoi(yytext);
                      return ENTIER;
#endif
                    }
{CHAINE_LIT}        { emit_token("CHAINE", yytext);
#ifdef PARSER_H
                      yylval.chaine = strdup(yytext);
                      return CHAINE;
#endif
                    }
\"[^"\n]*           { report_lex_error("chaine de caracteres non fermee", yytext); }

{IDENT}             { emit_token("IDENTIFIANT", yytext);
#ifdef PARSER_H
                      yylval.chaine = strdup(yytext);
                      return IDENTIFIANT;
#endif
                    }

"<-"                { emit_token("AFFECTATION", yytext);
#ifdef PARSER_H
                      return AFFECTATION;
#endif
                    }
"<="                { emit_token("INF_EGAL", yytext);
#ifdef PARSER_H
                      return INF_EGAL;
#endif
                    }
">="                { emit_token("SUP_EGAL", yytext);
#ifdef PARSER_H
                      return SUP_EGAL;
#endif
                    }
"<>"|"!="           { emit_token("DIFF", yytext);
#ifdef PARSER_H
                      return DIFF;
#endif
                    }
"<"                 { emit_token("INF", yytext);
#ifdef PARSER_H
                      return INF;
#endif
                    }
">"                 { emit_token("SUP", yytext);
#ifdef PARSER_H
                      return SUP;
#endif
                    }
"="                 { emit_token("EGAL", yytext);
#ifdef PARSER_H
                      return EGAL;
#endif
                    }
"+"                 { emit_token("PLUS", yytext);
#ifdef PARSER_H
                      return PLUS;
#endif
                    }
"-"                 { emit_token("MOINS", yytext);
#ifdef PARSER_H
                      return MOINS;
#endif
                    }
"*"                 { emit_token("MULT", yytext);
#ifdef PARSER_H
                      return MULT;
#endif
                    }
"/"                 { emit_token("DIV", yytext);
#ifdef PARSER_H
                      return DIV;
#endif
                    }
":"                 { emit_token("DEUX_POINTS", yytext);
#ifdef PARSER_H
                      return DEUX_POINTS;
#endif
                    }
","                 { emit_token("VIRGULE", yytext);
#ifdef PARSER_H
                      return VIRGULE;
#endif
                    }
";"                 { emit_token("POINT_VIRGULE", yytext);
#ifdef PARSER_H
                      return POINT_VIRGULE;
#endif
                    }
"("                 { emit_token("PAR_OUVRANTE", yytext);
#ifdef PARSER_H
                      return PAR_OUVRANTE;
#endif
                    }
")"                 { emit_token("PAR_FERMANTE", yytext);
#ifdef PARSER_H
                      return PAR_FERMANTE;
#endif
                    }

.                   { report_lex_error("caractere ou lexeme interdit", yytext); }

%%

#ifndef PARSER_H
int main(void) {
    lex_demo_mode = 1;
    yylex();
    if (lexical_errors > 0) {
        fprintf(stderr, "Analyse lexicale : ECHEC (%d erreur(s))\n", lexical_errors);
        return 1;
    }
    printf("Analyse lexicale : OK\n");
    return 0;
}
#endif
