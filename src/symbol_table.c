#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "symbol_table.h"

static SymbolEntry *head = NULL;
static ScopeNode *current_scope = NULL;

void symtab_init(void) {
    symtab_free();
    scope_push("global", SYM_VARIABLE, TYPE_VOID);
}

void symtab_free(void) {
    SymbolEntry *curr = head;
    while (curr != NULL) {
        SymbolEntry *tmp = curr;
        curr = curr->next;
        free(tmp);
    }
    head = NULL;

    while (current_scope != NULL) {
        ScopeNode *tmp = current_scope;
        current_scope = current_scope->parent;
        free(tmp);
    }
}

void scope_push(const char *name, SymbolKind kind, DataType return_type) {
    ScopeNode *node = (ScopeNode *)malloc(sizeof(ScopeNode));
    if (!node) return;
    snprintf(node->name, MAX_SCOPE_LEN, "%s", name ? name : "global");
    node->kind = kind;
    node->return_type = return_type;
    node->parent = current_scope;
    current_scope = node;
}

void scope_pop(void) {
    if (current_scope != NULL && current_scope->parent != NULL) {
        ScopeNode *tmp = current_scope;
        current_scope = current_scope->parent;
        free(tmp);
    }
}

ScopeNode *scope_current(void) {
    return current_scope;
}

SymbolEntry *symtab_lookup_in_scope(const char *nom, const char *scope) {
    SymbolEntry *curr = head;
    while (curr != NULL) {
        if (strcmp(curr->nom, nom) == 0 && strcmp(curr->scope, scope) == 0) {
            return curr;
        }
        curr = curr->next;
    }
    return NULL;
}

SymbolEntry *symtab_lookup(const char *nom) {
    ScopeNode *sc = current_scope;
    while (sc != NULL) {
        SymbolEntry *found = symtab_lookup_in_scope(nom, sc->name);
        if (found != NULL) {
            return found;
        }
        sc = sc->parent;
    }
    return NULL;
}

int symtab_insert_var(const char *nom, SymbolKind kind, DataType type, int ligne) {
    const char *sc_name = current_scope ? current_scope->name : "global";
    if (symtab_lookup_in_scope(nom, sc_name) != NULL) {
        return 0; /* Declaration multiple dans la meme portee */
    }
    SymbolEntry *entry = (SymbolEntry *)calloc(1, sizeof(SymbolEntry));
    if (!entry) return 0;

    snprintf(entry->nom, MAX_NAME_LEN, "%s", nom);
    entry->kind = kind;
    entry->type = type;
    snprintf(entry->scope, MAX_SCOPE_LEN, "%s", sc_name);
    entry->ligne_decl = ligne;
    entry->param_count = 0;
    entry->next = head;
    head = entry;
    return 1;
}

int symtab_insert_subprogram(const char *nom, SymbolKind kind, DataType return_type,
                             int param_count, const ParamInfo *params, int ligne) {
    const char *sc_name = current_scope ? current_scope->name : "global";
    if (symtab_lookup_in_scope(nom, sc_name) != NULL) {
        return 0;
    }
    SymbolEntry *entry = (SymbolEntry *)calloc(1, sizeof(SymbolEntry));
    if (!entry) return 0;

    snprintf(entry->nom, MAX_NAME_LEN, "%s", nom);
    entry->kind = kind;
    entry->type = (kind == SYM_PROCEDURE) ? TYPE_VOID : return_type;
    snprintf(entry->scope, MAX_SCOPE_LEN, "%s", sc_name);
    entry->ligne_decl = ligne;
    entry->param_count = (param_count > MAX_PARAMS) ? MAX_PARAMS : param_count;
    for (int i = 0; i < entry->param_count; i++) {
        entry->params[i] = params[i];
    }
    entry->next = head;
    head = entry;
    return 1;
}

const char *type_to_str(DataType t) {
    switch (t) {
        case TYPE_ENTIER:  return "Entier";
        case TYPE_REEL:    return "Reel";
        case TYPE_CHAINE:  return "Chaine";
        case TYPE_BOOLEEN: return "Booleen";
        case TYPE_VOID:    return "Aucun";
        default:           return "Inconnu";
    }
}

const char *kind_to_str(SymbolKind k) {
    switch (k) {
        case SYM_VARIABLE:  return "Variable";
        case SYM_PARAMETRE: return "Parametre";
        case SYM_FONCTION:  return "Fonction";
        case SYM_PROCEDURE: return "Procedure";
        default:            return "Inconnu";
    }
}

DataType promote_numeric_type(DataType t1, DataType t2, int *compatible) {
    *compatible = 0;
    if (t1 == TYPE_INCONNU || t2 == TYPE_INCONNU) {
        return TYPE_INCONNU;
    }
    if ((t1 == TYPE_ENTIER || t1 == TYPE_REEL) && (t2 == TYPE_ENTIER || t2 == TYPE_REEL)) {
        *compatible = 1;
        if (t1 == TYPE_REEL || t2 == TYPE_REEL) {
            return TYPE_REEL;
        }
        return TYPE_ENTIER;
    }
    return TYPE_INCONNU;
}

int is_assignable(DataType target, DataType expr_type) {
    if (target == TYPE_INCONNU || expr_type == TYPE_INCONNU) {
        return 1; /* Eviter la cascade d'erreurs apres une erreur deja signalee */
    }
    if (target == expr_type) {
        return 1;
    }
    /* Conversion implicite Entier -> Reel autorisee; Reel -> Entier interdite */
    if (target == TYPE_REEL && expr_type == TYPE_ENTIER) {        return 1;
    }
    return 0;
}

 void symtab_print(void) {
    printf("\n--- Table des symboles ---\n");

    SymbolEntry *curr = head;

    while (curr != NULL) {
        printf("Nom: %-15s | Nature: %-10s | Type: %-8s | Portee: %-12s | Ligne: %d",
               curr->nom, kind_to_str(curr->kind), type_to_str(curr->type),
               curr->scope, curr->ligne_decl);

        if (curr->kind == SYM_FONCTION || curr->kind == SYM_PROCEDURE) {
            printf(" | Params: %d (", curr->param_count);

            for (int i = 0; i < curr->param_count; i++) {
                printf("%s: %s%s", curr->params[i].nom,
                       type_to_str(curr->params[i].type),
                       (i + 1 < curr->param_count) ? ", " : "");
            }

            printf(")");
        }

        printf("\n");
        curr = curr->next;
    }
}

