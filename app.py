
from pathlib import Path
import os
import re
import subprocess
from reportlab.lib.pagesizes import A4
from reportlab.platypus import (
    SimpleDocTemplate,
    Paragraph,
    Spacer,
    Preformatted,
    Table,
    TableStyle,
    PageBreak,
    KeepTogether
)

from reportlab.lib.styles import (
    getSampleStyleSheet,
    ParagraphStyle
)

from reportlab.lib.enums import TA_CENTER, TA_LEFT
from reportlab.lib import colors
from reportlab.lib.units import cm
from io import BytesIO
from flask import send_file

from flask import Flask, jsonify, render_template, request

# Chemin du projet
BASE_DIR = Path(__file__).resolve().parent
COMPILER = BASE_DIR / "compilateur.exe"

app = Flask(
    __name__,
    template_folder=str(BASE_DIR / "web" / "templates"),
    static_folder=str(BASE_DIR / "web" / "static")
)


@app.route("/")
def index():
    return render_template("index.html")


@app.route("/tests", methods=["GET"])
def liste_tests():
    tests = []

    for categorie in ["valides", "invalides"]:
        dossier = BASE_DIR / "tests" / categorie

        if dossier.is_dir():
            for fichier in sorted(dossier.glob("*.algo")):
                tests.append({
                    "nom": fichier.stem,
                    "categorie": categorie,
                    "fichier": fichier.name
                })

    return jsonify({"tests": tests})


@app.route("/charger-test", methods=["POST"])
def charger_test():
    data = request.get_json(silent=True) or {}
    nom_fichier = data.get("fichier", "")

    if not isinstance(nom_fichier, str):
        return jsonify({"error": "Nom de fichier invalide."}), 400

    fichier_trouve = None

    for categorie in ["valides", "invalides"]:
        candidat = BASE_DIR / "tests" / categorie / nom_fichier

        if candidat.is_file() and candidat.suffix == ".algo":
            fichier_trouve = candidat
            break

    if fichier_trouve is None:
        return jsonify({"error": "Fichier de test introuvable."}), 404

    try:
        contenu = fichier_trouve.read_text(encoding="utf-8-sig")
        return jsonify({"code": contenu})

    except (OSError, UnicodeError):
        return jsonify({"error": "Impossible de lire ce fichier."}), 500


@app.route("/analyser", methods=["POST"])
def analyser():
    data = request.get_json(silent=True) or {}
    code = data.get("code", "")

    if not isinstance(code, str) or not code.strip():
        return jsonify({"error": "Veuillez saisir un algorithme."}), 400

    if len(code) > 100_000:
        return jsonify({"error": "Le programme est trop volumineux."}), 400

    if not COMPILER.is_file():
        return jsonify({
            "error": "compilateur.exe est introuvable. Compilez d'abord le projet."
        }), 500

    try:
        process = subprocess.run(
            [str(COMPILER)],
            input=code,
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            cwd=str(BASE_DIR),
            timeout=10,
            env={**os.environ, "COMPILER_SHOW_TOKENS": "1"},
        )

    except subprocess.TimeoutExpired:
        return jsonify({
            "error": "Le compilateur a dépassé le délai de 10 secondes."
        }), 504

    except OSError as error:
        return jsonify({
            "error": f"Impossible de lancer le compilateur : {error}"
        }), 500

    # Récupération de la sortie réelle du compilateur
    output = process.stdout + "\n" + process.stderr
    output = output.strip()

    # Lecture des trois résultats d'analyse
    lexical = bool(re.search(
        r"^Analyse lexicale\s*:\s*OK\s*$",
        output, re.MULTILINE | re.IGNORECASE
    ))

    syntax = bool(re.search(
        r"^Analyse syntaxique\s*:\s*OK\s*$",
        output, re.MULTILINE | re.IGNORECASE
    ))

    semantic = bool(re.search(
        r"^Analyse semantique\s*:\s*OK\s*$",
        output, re.MULTILINE | re.IGNORECASE
    ))

    # Résultat global : les trois analyses doivent réussir
    valid = bool(re.search(
        r"^ALGORITHME VALIDE\s*$",
        output, re.MULTILINE | re.IGNORECASE
    ))

        # Extraction des tokens
    token_lines = []

    for line in output.splitlines():
        match = re.match(r"^TOKEN\|(\d+)\|([^|]+)\|(.*)$", line)

        if match:
            ligne = match.group(1)
            nom = match.group(2)
            lexeme = match.group(3)

            token_lines.append(
                f"Ligne {ligne} | {nom} | {lexeme}"
            )

    tokens = "\n".join(token_lines)

    if not tokens:
        tokens = "Aucun token récupéré."

    # Extraction des messages d'erreur et des statuts
    diagnostic_lines = []

    for line in output.splitlines():
        if (
            "Erreur" in line
            or line.startswith("Analyse ")
            or "ALGORITHME VALIDE" in line
            or "ALGORITHME INVALIDE" in line
        ):
            diagnostic_lines.append(line)

    diagnostics = "\n".join(diagnostic_lines)

    if not diagnostics:
        diagnostics = output or "Le compilateur n'a retourné aucun message."

    # Extraction de la table des symboles
    if "--- Table des symboles ---" in output:
        symbols = output.split("--- Table des symboles ---", 1)[1]
        symbols = re.split(
            r"^ALGORITHME (?:INVALIDE|VALIDE)\s*$",
            symbols,
            maxsplit=1,
            flags=re.MULTILINE
        )[0].strip()
    else:
        symbols = "Aucune table des symboles disponible."

    return jsonify({
        "lexical": lexical,
        "syntax": syntax,
        "semantic": semantic,
        "valid": valid,
        "diagnostics": diagnostics,
        "symbols": symbols,
        "tokens": tokens
    })


@app.route("/rapport-pdf", methods=["POST"])
def rapport_pdf():
    from datetime import datetime

    data = request.get_json(silent=True) or {}

    code = str(data.get("code", ""))
    lexical = bool(data.get("lexical", False))
    syntax = bool(data.get("syntax", False))
    semantic = bool(data.get("semantic", False))
    diagnostics = str(data.get("diagnostics", ""))
    symbols = str(data.get("symbols", ""))

    # Nettoyage des caractères de séparation
    symbols = symbols.replace("\t", " | ")
    symbols = symbols.replace("■", " | ")
    symbols = re.sub(r"[\x00-\x08\x0b-\x1f\x7f]", " | ", symbols)

    buffer = BytesIO()

    document = SimpleDocTemplate(
        buffer,
        pagesize=A4,
        rightMargin=1.8 * cm,
        leftMargin=1.8 * cm,
        topMargin=2.2 * cm,
        bottomMargin=2 * cm,
        title="Rapport d'analyse du mini-compilateur",
        author="Mini-Compilateur INF325"
    )

    styles = getSampleStyleSheet()

    styles.add(ParagraphStyle(
        name="ReportTitle",
        parent=styles["Title"],
        fontName="Helvetica-Bold",
        fontSize=19,
        leading=24,
        textColor=colors.HexColor("#17365D"),
        alignment=TA_CENTER,
        spaceAfter=8
    ))

    styles.add(ParagraphStyle(
        name="Subtitle",
        parent=styles["Normal"],
        fontSize=9,
        textColor=colors.HexColor("#64748B"),
        alignment=TA_CENTER,
        spaceAfter=18
    ))

    styles.add(ParagraphStyle(
        name="SectionTitle",
        parent=styles["Heading2"],
        fontName="Helvetica-Bold",
        fontSize=12,
        leading=16,
        textColor=colors.HexColor("#17365D"),
        spaceBefore=12,
        spaceAfter=8
    ))

    styles.add(ParagraphStyle(
        name="CodeBlock",
        fontName="Courier",
        fontSize=7,
        leading=9,
        textColor=colors.HexColor("#263238"),
        backColor=colors.HexColor("#F1F5F9"),
        borderColor=colors.HexColor("#CBD5E1"),
        borderWidth=0.5,
        borderPadding=8,
        spaceAfter=8
    ))

    styles.add(ParagraphStyle(
        name="SmallText",
        parent=styles["Normal"],
        fontSize=8,
        leading=11,
        textColor=colors.HexColor("#334155")
    ))

    elements = []

    # En-tête du rapport
    elements.append(Paragraph(
        "RAPPORT D'ANALYSE",
        styles["ReportTitle"]
    ))

    elements.append(Paragraph(
        "MINI-COMPILATEUR — INF325<br/>"
        f"Généré le {datetime.now().strftime('%d/%m/%Y à %H:%M')}",
        styles["Subtitle"]
    ))

    # Résultats des analyses
    elements.append(Paragraph(
        "1. Résultats des analyses",
        styles["SectionTitle"]
    ))

    def statut_analyse(nom, resultat):
        texte = "RÉUSSIE" if resultat else "ÉCHEC"
        fond = colors.HexColor("#DCFCE7") if resultat else colors.HexColor("#FEE2E2")
        couleur = colors.HexColor("#166534") if resultat else colors.HexColor("#991B1B")

        return [
            Paragraph(f"<b>{nom}</b>", styles["SmallText"]),
            Paragraph(
                f'<font color="{couleur.hexval()}"><b>{texte}</b></font>',
                styles["SmallText"]
            ),
            fond
        ]

    statuts = [
        statut_analyse("Analyse lexicale", lexical),
        statut_analyse("Analyse syntaxique", syntax),
        statut_analyse("Analyse sémantique", semantic)
    ]

    tableau_statuts = Table(
        [
            [
                Paragraph("<b>Analyse lexicale</b>", styles["SmallText"]),
                Paragraph("<b>Analyse syntaxique</b>", styles["SmallText"]),
                Paragraph("<b>Analyse sémantique</b>", styles["SmallText"])
            ],
            [
                Paragraph(
                    '<font color="#166534"><b>RÉUSSIE</b></font>'
                    if lexical else
                    '<font color="#991B1B"><b>ÉCHEC</b></font>',
                    styles["SmallText"]
                ),
                Paragraph(
                    '<font color="#166534"><b>RÉUSSIE</b></font>'
                    if syntax else
                    '<font color="#991B1B"><b>ÉCHEC</b></font>',
                    styles["SmallText"]
                ),
                Paragraph(
                    '<font color="#166534"><b>RÉUSSIE</b></font>'
                    if semantic else
                    '<font color="#991B1B"><b>ÉCHEC</b></font>',
                    styles["SmallText"]
                )
            ]
        ],
        colWidths=[5.5 * cm, 5.5 * cm, 5.5 * cm]
    )

    tableau_statuts.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#E2E8F0")),
        ("BACKGROUND", (0, 1), (0, 1),
         colors.HexColor("#DCFCE7") if lexical else colors.HexColor("#FEE2E2")),
        ("BACKGROUND", (1, 1), (1, 1),
         colors.HexColor("#DCFCE7") if syntax else colors.HexColor("#FEE2E2")),
        ("BACKGROUND", (2, 1), (2, 1),
         colors.HexColor("#DCFCE7") if semantic else colors.HexColor("#FEE2E2")),
        ("GRID", (0, 0), (-1, -1), 0.5, colors.HexColor("#CBD5E1")),
        ("ALIGN", (0, 0), (-1, -1), "CENTER"),
        ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
        ("TOPPADDING", (0, 0), (-1, -1), 9),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 9)
    ]))

    elements.append(tableau_statuts)

    # Code source
    elements.append(Paragraph(
        "2. Code source",
        styles["SectionTitle"]
    ))

    elements.append(Preformatted(
        code or "Aucun code source fourni.",
        styles["CodeBlock"]
    ))

    # Diagnostics
    elements.append(Paragraph(
        "3. Messages et diagnostics",
        styles["SectionTitle"]
    ))

    elements.append(Preformatted(
        diagnostics or "Aucun message de diagnostic.",
        styles["CodeBlock"]
    ))

    # Table des symboles
    elements.append(Paragraph(
        "4. Table des symboles",
        styles["SectionTitle"]
    ))

    elements.append(Preformatted(
        symbols or "Aucune table des symboles disponible.",
        styles["CodeBlock"]
    ))

    # Pied de page
    def pied_de_page(canvas, doc):
        canvas.saveState()

        largeur, hauteur = A4

        canvas.setStrokeColor(colors.HexColor("#CBD5E1"))
        canvas.setLineWidth(0.5)
        canvas.line(1.8 * cm, 1.5 * cm, largeur - 1.8 * cm, 1.5 * cm)

        canvas.setFont("Helvetica", 8)
        canvas.setFillColor(colors.HexColor("#64748B"))

        canvas.drawString(
            1.8 * cm,
            1.05 * cm,
            "Mini-Compilateur INF325"
        )

        canvas.drawRightString(
            largeur - 1.8 * cm,
            1.05 * cm,
            f"Page {doc.page}"
        )

        canvas.restoreState()

    document.build(
        elements,
        onFirstPage=pied_de_page,
        onLaterPages=pied_de_page
    )

    buffer.seek(0)

    return send_file(
        buffer,
        as_attachment=True,
        download_name="rapport_analyse.pdf",
        mimetype="application/pdf"
    )

if __name__ == "__main__":
    print("Mini-Compilateur INF325")
    print("Application disponible sur http://127.0.0.1:5000")

    app.run(
        host="127.0.0.1",
        port=5000,
        debug=False
    )
