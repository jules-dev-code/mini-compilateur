
from pathlib import Path
import os
import re
import subprocess
from reportlab.lib.pagesizes import A4
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Preformatted
from reportlab.lib.styles import getSampleStyleSheet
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
    data = request.get_json()

    code = data.get("code", "")
    lexical = data.get("lexical", "")
    syntax = data.get("syntax", "")
    semantic = data.get("semantic", "")
    diagnostics = data.get("diagnostics", "")
    symbols = data.get("symbols", "")

    buffer = BytesIO()

    document = SimpleDocTemplate(
        buffer,
        pagesize=A4,
        rightMargin=2 * cm,
        leftMargin=2 * cm,
        topMargin=2 * cm,
        bottomMargin=2 * cm
    )

    styles = getSampleStyleSheet()
    elements = []

    elements.append(Paragraph("Rapport d'analyse du mini-compilateur", styles["Title"]))
    elements.append(Spacer(1, 20))

    elements.append(Paragraph("Code source", styles["Heading2"]))
    elements.append(Preformatted(code, styles["Code"]))
    elements.append(Spacer(1, 15))

    elements.append(Paragraph("Résultats des analyses", styles["Heading2"]))
    elements.append(Paragraph(f"Analyse lexicale : {lexical}", styles["Normal"]))
    elements.append(Paragraph(f"Analyse syntaxique : {syntax}", styles["Normal"]))
    elements.append(Paragraph(f"Analyse sémantique : {semantic}", styles["Normal"]))
    elements.append(Spacer(1, 15))

    elements.append(Paragraph("Messages et diagnostics", styles["Heading2"]))
    elements.append(Preformatted(diagnostics or "Aucun message.", styles["Code"]))
    elements.append(Spacer(1, 15))

    elements.append(Paragraph("Table des symboles", styles["Heading2"]))
    elements.append(Preformatted(symbols or "Aucune donnée.", styles["Code"]))

    document.build(elements)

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
