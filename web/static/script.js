
/* =====================================================
   MINI-COMPILATEUR — SCRIPT PRINCIPAL
   Gestion des analyses, tests, grammaire et PDF
   ===================================================== */


/* =====================================================
   1. RÉCUPÉRATION DES ÉLÉMENTS HTML
   ===================================================== */

const analyzeButton = document.getElementById("analyze-button");
const pdfButton = document.getElementById("pdf-button");
const codeEditor = document.getElementById("code-editor");
// Initialisation de CodeMirror
const editor = CodeMirror.fromTextArea(codeEditor, {
    mode: "algo",
    lineNumbers: true,
    indentUnit: 4,
    tabSize: 4,
    lineWrapping: false,
    autofocus: false
});

const globalStatus = document.getElementById("global-status");

const lexicalStatus = document.getElementById("lexical-status");
const syntaxStatus = document.getElementById("syntax-status");
const semanticStatus = document.getElementById("semantic-status");

const lexicalItem = document.getElementById("lexical-item");
const syntaxItem = document.getElementById("syntax-item");
const semanticItem = document.getElementById("semantic-item");

const diagnosticsOutput = document.getElementById("diagnostics-output");
const symbolsOutput = document.getElementById("symbols-output");
const tokensOutput = document.getElementById("tokens-output");

const terminalsOutput = document.getElementById("terminals-output");
const nonterminalsOutput = document.getElementById("nonterminals-output");
const grammarRulesOutput = document.getElementById("grammar-rules-output");

const testSelect = document.getElementById("test-select");
const loadTestButton = document.getElementById("load-test-button");
const testMessage = document.getElementById("test-message");


/* =====================================================
   2. FONCTIONS UTILITAIRES
   ===================================================== */

function updateAnalysisStyle(element, status, errorClass) {

    element.classList.remove(
        "success",
        "lexical-error",
        "syntax-error",
        "semantic-error"
    );

    const normalizedStatus = status.trim().toUpperCase();

    if (normalizedStatus === "OK") {
        element.classList.add("success");
    } else if (
        normalizedStatus === "ÉCHEC" ||
        normalizedStatus === "ECHEC"
    ) {
        element.classList.add(errorClass);
    }
}


function resetAnalysis() {

    lexicalStatus.textContent = "—";
    syntaxStatus.textContent = "—";
    semanticStatus.textContent = "—";

    [lexicalItem, syntaxItem, semanticItem].forEach(element => {
        element.classList.remove(
            "success",
            "lexical-error",
            "syntax-error",
            "semantic-error"
        );
    });

    globalStatus.textContent = "Analyse en cours";

    diagnosticsOutput.textContent = "Transmission au compilateur...";

    symbolsOutput.innerHTML =
        '<tr><td colspan="6">Analyse en cours...</td></tr>';

    tokensOutput.innerHTML =
        '<tr><td colspan="3">Analyse en cours...</td></tr>';
}


function setGlobalStatus(valid) {

    globalStatus.textContent = valid
        ? "ALGORITHME VALIDE"
        : "ALGORITHME INVALIDE";

    globalStatus.style.backgroundColor = valid
        ? "#edf6f0"
        : "#fbefed";

    globalStatus.style.color = valid
        ? "#237a52"
        : "#bd4646";
}


function displayEmptyRow(container, columnCount, message) {

    const row = document.createElement("tr");
    const cell = document.createElement("td");

    cell.colSpan = columnCount;
    cell.textContent = message;

    row.appendChild(cell);
    container.replaceChildren(row);
}


/* =====================================================
   3. AFFICHAGE DE LA TABLE DES SYMBOLES
   ===================================================== */

function displaySymbols(symbols) {

    symbolsOutput.innerHTML = "";

    if (!symbols || !symbols.trim()) {
        displayEmptyRow(
            symbolsOutput,
            6,
            "Aucune donnée disponible."
        );
        return;
    }

    const symbolLines = symbols.split("\n");

    symbolLines.forEach(line => {

        const match = line.match(
            /Nom:\s*(.*?)\s*\|\s*Nature:\s*(.*?)\s*\|\s*Type:\s*(.*?)\s*\|\s*Portee:\s*(.*?)\s*\|\s*Ligne:\s*(\d+)(?:\s*\|\s*Params:\s*(.*))?/
        );

        if (!match) {
            return;
        }

        const row = document.createElement("tr");

        const values = [
            match[1],
            match[2],
            match[3],
            match[4],
            match[5],
            match[6] || "—"
        ];

        values.forEach(value => {

            const cell = document.createElement("td");

            cell.textContent = value.trim();

            row.appendChild(cell);
        });

        symbolsOutput.appendChild(row);
    });

    if (symbolsOutput.children.length === 0) {
        displayEmptyRow(
            symbolsOutput,
            6,
            "Aucune donnée exploitable."
        );
    }
}


/* =====================================================
   4. AFFICHAGE DES TOKENS
   ===================================================== */

function displayTokens(tokens) {

    tokensOutput.innerHTML = "";

    const tokenLines = (tokens || "")
        .split("\n")
        .filter(line => line.trim() !== "");

    tokenLines.forEach(line => {

        const match = line.match(
            /^Ligne (\d+) \| ([^|]+) \| (.*)$/
        );

        if (!match) {
            return;
        }

        const row = document.createElement("tr");

        [match[1], match[2], match[3]].forEach(value => {

            const cell = document.createElement("td");

            cell.textContent = value;

            row.appendChild(cell);
        });

        tokensOutput.appendChild(row);
    });

    if (tokensOutput.children.length === 0) {
        displayEmptyRow(
            tokensOutput,
            3,
            "Aucun token disponible."
        );
    }
}


/* =====================================================
   5. ANALYSE DU PROGRAMME
   ===================================================== */

analyzeButton.addEventListener("click", async () => {

    const code = editor.getValue().trim();

    if (!code) {
        alert("Veuillez écrire un algorithme avant de lancer l'analyse.");
        codeEditor.focus();
        return;
    }

    analyzeButton.disabled = true;
    analyzeButton.textContent = "Analyse en cours...";

    resetAnalysis();

    try {

        const response = await fetch("/analyser", {
            method: "POST",

            headers: {
                "Content-Type": "application/json"
            },

            body: JSON.stringify({
                code: code
            })
        });

        const result = await response.json();

        if (!response.ok) {
            throw new Error(
                result.error || "Une erreur est survenue sur le serveur."
            );
        }

        /* Résultats des trois analyses */

        lexicalStatus.textContent =
            result.lexical ? "OK" : "ÉCHEC";

        syntaxStatus.textContent =
            result.syntax ? "OK" : "ÉCHEC";

        semanticStatus.textContent =
            result.semantic ? "OK" : "ÉCHEC";


        /* Application des couleurs */

        updateAnalysisStyle(
            lexicalItem,
            lexicalStatus.textContent,
            "lexical-error"
        );

        updateAnalysisStyle(
            syntaxItem,
            syntaxStatus.textContent,
            "syntax-error"
        );

        updateAnalysisStyle(
            semanticItem,
            semanticStatus.textContent,
            "semantic-error"
        );


        /* Résultat général */

        setGlobalStatus(result.valid);


        /* Diagnostics */

        diagnosticsOutput.textContent =
            result.diagnostics || "Aucun message.";


        /* Table des symboles */

        displaySymbols(result.symbols);


        /* Tokens */

        displayTokens(result.tokens);


    } catch (error) {

        globalStatus.textContent = "ERREUR";

        globalStatus.style.backgroundColor = "#fbefed";
        globalStatus.style.color = "#bd4646";

        diagnosticsOutput.textContent =
            "Impossible d'effectuer l'analyse.\n\n" + error.message;

        displayEmptyRow(
            symbolsOutput,
            6,
            "Analyse interrompue."
        );

        displayEmptyRow(
            tokensOutput,
            3,
            "Aucun token disponible."
        );

    } finally {

        analyzeButton.disabled = false;
        analyzeButton.textContent = "Analyser le programme";
    }
});


/* =====================================================
   6. CHARGEMENT DES PROGRAMMES DE TEST
   ===================================================== */

async function loadTestList() {

    try {

        const response = await fetch("/tests");

        const data = await response.json();

        if (!response.ok) {
            throw new Error(
                data.error || "Impossible de charger les tests."
            );
        }

        testSelect.innerHTML =
            '<option value="">Choisir un test...</option>';

        const groupes = {
            valides: "Programmes valides",
            invalides: "Programmes invalides"
        };

        for (const categorie of ["valides", "invalides"]) {

            const optgroup = document.createElement("optgroup");

            optgroup.label = groupes[categorie];

            data.tests
                .filter(test => test.categorie === categorie)
                .forEach(test => {

                    const option = document.createElement("option");

                    option.value = test.fichier;
                    option.textContent = test.nom;

                    optgroup.appendChild(option);
                });

            testSelect.appendChild(optgroup);
        }

        testMessage.textContent =
            `${data.tests.length} tests disponibles.`;

    } catch (error) {

        testMessage.textContent = error.message;
    }
}


/* =====================================================
   7. CHARGEMENT D'UN TEST DANS L'ÉDITEUR
   ===================================================== */

loadTestButton.addEventListener("click", async () => {

    const fichier = testSelect.value;

    if (!fichier) {

        testMessage.textContent =
            "Veuillez sélectionner un programme de test.";

        return;
    }

    try {

        loadTestButton.disabled = true;
        loadTestButton.textContent = "Chargement...";

        const response = await fetch("/charger-test", {

            method: "POST",

            headers: {
                "Content-Type": "application/json"
            },

            body: JSON.stringify({
                fichier: fichier
            })
        });

        const data = await response.json();

        if (!response.ok) {
            throw new Error(
                data.error || "Erreur lors du chargement du test."
            );
        }

        editor.setValue(data.code);

        testMessage.textContent =
            "Programme chargé. Vous pouvez maintenant lancer l'analyse.";

        codeEditor.focus();

    } catch (error) {

        testMessage.textContent = error.message;

    } finally {

        loadTestButton.disabled = false;
        loadTestButton.textContent = "Charger le test";
    }
});


/* =====================================================
   8. TERMINAUX DE LA GRAMMAIRE
   ===================================================== */

const terminals = [

    "ALGORITHME",
    "VARIABLES",
    "DEBUT",
    "FIN",

    "FONCTION",
    "FIN_FONCTION",
    "PROCEDURE",
    "FIN_PROCEDURE",
    "RETOURNER",

    "TOK_TYPE_ENTIER",
    "TOK_TYPE_REEL",

    "LIRE",
    "ECRIRE",

    "ET",
    "OU",
    "NON",

    "ENTIER",
    "REEL",
    "CHAINE",
    "IDENTIFIANT",

    "AFFECTATION",

    "INF_EGAL",
    "SUP_EGAL",
    "DIFF",
    "INF",
    "SUP",
    "EGAL",

    "PLUS",
    "MOINS",
    "MULT",
    "DIV",

    "DEUX_POINTS",
    "VIRGULE",
    "POINT_VIRGULE",

    "PAR_OUVRANTE",
    "PAR_FERMANTE"
];

terminalsOutput.textContent = terminals.join(" • ");


/* =====================================================
   9. NON-TERMINAUX DE LA GRAMMAIRE
   ===================================================== */

const nonterminals = [

    "programme",
    "sous_programmes_opt",
    "sous_programme",

    "declaration_fonction",
    "declaration_procedure",

    "liste_params_opt",
    "liste_params",
    "param_item",

    "bloc_variables_opt",
    "liste_declarations",
    "declaration_ligne",
    "liste_ident",

    "type_simple",
    "bloc_principal",
    "liste_instructions_opt",
    "instruction",

    "affectation",
    "lecture",
    "ecriture",
    "appel_procedure_stmt",
    "retour",

    "liste_args_opt",
    "liste_args",

    "expr",
    "expr_arith",
    "terme",
    "facteur",

    "appel_fonction"
];

nonterminalsOutput.textContent = nonterminals.join(" • ");


/* =====================================================
   10. RÈGLES DE PRODUCTION
   ===================================================== */

const grammarRules = `programme → ALGORITHME IDENTIFIANT sous_programmes_opt bloc_variables_opt bloc_principal

sous_programmes_opt → ε
                      | sous_programmes_opt sous_programme

sous_programme → declaration_fonction
                 | declaration_procedure

declaration_fonction → FONCTION IDENTIFIANT ( liste_params_opt ) : type_simple bloc_variables_opt DEBUT liste_instructions_opt FIN_FONCTION

declaration_procedure → PROCEDURE IDENTIFIANT ( liste_params_opt ) bloc_variables_opt DEBUT liste_instructions_opt FIN_PROCEDURE

liste_params_opt → ε
                   | liste_params

liste_params → param_item
              | liste_params , param_item

param_item → IDENTIFIANT : type_simple
            | IDENTIFIANT

bloc_variables_opt → ε
                     | VARIABLES liste_declarations

liste_declarations → ε
                     | liste_declarations declaration_ligne

declaration_ligne → liste_ident : type_simple ;

liste_ident → IDENTIFIANT
              | liste_ident , IDENTIFIANT

type_simple → TOK_TYPE_ENTIER
              | TOK_TYPE_REEL

bloc_principal → DEBUT liste_instructions_opt FIN

liste_instructions_opt → ε
                         | liste_instructions_opt instruction

instruction → affectation ;
              | lecture ;
              | ecriture ;
              | appel_procedure_stmt ;
              | retour ;

affectation → IDENTIFIANT AFFECTATION expr

lecture → LIRE ( IDENTIFIANT )

ecriture → ECRIRE ( expr )
           | ECRIRE ( CHAINE )

appel_procedure_stmt → IDENTIFIANT ( liste_args_opt )

retour → RETOURNER expr
        | RETOURNER

liste_args_opt → ε
                 | liste_args

liste_args → expr
            | liste_args , expr

expr → expr_arith
      | expr ET expr
      | expr OU expr
      | NON expr
      | expr INF expr
      | expr SUP expr
      | expr INF_EGAL expr
      | expr SUP_EGAL expr
      | expr EGAL expr
      | expr DIFF expr

expr_arith → terme
            | expr_arith PLUS terme
            | expr_arith MOINS terme

terme → facteur
       | terme MULT facteur
       | terme DIV facteur

facteur → ENTIER
         | REEL
         | IDENTIFIANT
         | appel_fonction
         | ( expr )
         | MOINS facteur

appel_fonction → IDENTIFIANT ( liste_args_opt )`;

grammarRulesOutput.textContent = grammarRules.trim();


/* =====================================================
   11. GÉNÉRATION DU RAPPORT PDF
   ===================================================== */

pdfButton.addEventListener("click", async () => {

    const code = editor.getValue();

    if (!code.trim()) {

        alert("Veuillez écrire un programme avant de télécharger le rapport.");

        codeEditor.focus();

        return;
    }

    try {

        pdfButton.disabled = true;
        pdfButton.textContent = "Génération du PDF...";

        const response = await fetch("/rapport-pdf", {

            method: "POST",

            headers: {
                "Content-Type": "application/json"
            },

            body: JSON.stringify({

                code: code,

                lexical: lexicalStatus.textContent,

                syntax: syntaxStatus.textContent,

                semantic: semanticStatus.textContent,

                diagnostics: diagnosticsOutput.textContent,

                symbols: symbolsOutput.innerText
            })
        });

        if (!response.ok) {

            throw new Error(
                "Erreur lors de la génération du rapport PDF."
            );
        }

        const blob = await response.blob();

        const url = window.URL.createObjectURL(blob);

        const link = document.createElement("a");

        link.href = url;
        link.download = "rapport_analyse.pdf";

        document.body.appendChild(link);

        link.click();

        link.remove();

        window.URL.revokeObjectURL(url);

    } catch (error) {

        alert(error.message);

    } finally {

        pdfButton.disabled = false;
        pdfButton.textContent = "Télécharger le PDF";
    }
});


/* =====================================================
   12. INITIALISATION
   ===================================================== */

loadTestList();
