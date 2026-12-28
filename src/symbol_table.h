#ifndef SYMBOL_TABLE_H
#define SYMBOL_TABLE_H

#include <stddef.h>

#define MAX_PARAMS 32
#define MAX_NAME_LEN 128
#define MAX_SCOPE_LEN 128

typedef enum {
    TYPE_INCONNU = 0,
    TYPE_ENTIER,
    TYPE_REEL,
    TYPE_CHAINE,
    TYPE_BOOLEEN,
    TYPE_VOID
} DataType;

typedef enum {
    SYM_VARIABLE = 1,
    SYM_PARAMETRE,
    SYM_FONCTION,
    SYM_PROCEDURE
} SymbolKind;

typedef struct {
    char nom[MAX_NAME_LEN];
    DataType type;
} ParamInfo;

typedef struct SymbolEntry {
    char nom[MAX_NAME_LEN];
    SymbolKind kind;
    DataType type;
    char scope[MAX_SCOPE_LEN];
    int ligne_decl;
    int param_count;
    ParamInfo params[MAX_PARAMS];
    struct SymbolEntry *next;
} SymbolEntry;

typedef struct ScopeNode {
    char name[MAX_SCOPE_LEN];
    DataType return_type;
    SymbolKind kind;
    struct ScopeNode *parent;
} ScopeNode;

void symtab_init(void);
void symtab_free(void);

void scope_push(const char *name, SymbolKind kind, DataType return_type);
void scope_pop(void);
ScopeNode *scope_current(void);

int symtab_insert_var(const char *nom, SymbolKind kind, DataType type, int ligne);
int symtab_insert_subprogram(const char *nom, SymbolKind kind, DataType return_type,
                             int param_count, const ParamInfo *params, int ligne);

SymbolEntry *symtab_lookup(const char *nom);
SymbolEntry *symtab_lookup_in_scope(const char *nom, const char *scope);

const char *type_to_str(DataType t);
const char *kind_to_str(SymbolKind k);
DataType promote_numeric_type(DataType t1, DataType t2, int *compatible);
int is_assignable(DataType target, DataType expr_type);

void symtab_print(void);

#endif
