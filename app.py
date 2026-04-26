import os
from flask import Flask, render_template, request, redirect, url_for, flash
import mysql.connector
from mysql.connector import Error
from dotenv import load_dotenv

load_dotenv()

app = Flask(__name__)
app.secret_key = os.getenv("SECRET_KEY", "medieval-secret-key-change-me")


def get_db_connection():
    """Return a new MySQL connection using .env settings."""
    return mysql.connector.connect(
        host=os.getenv("MYSQL_HOST", "127.0.0.1"),
        port=int(os.getenv("MYSQL_PORT", 3306)),
        user=os.getenv("MYSQL_USER", "root"),
        password=os.getenv("MYSQL_PASSWORD", ""),
        database=os.getenv("MYSQL_DATABASE", "MedievalKingdom"),
    )


# ──────────────────────────────────────────────────────────────────────────────
# HOME / DASHBOARD
# ──────────────────────────────────────────────────────────────────────────────

@app.route("/")
def dashboard():
    stats = {
        "people_count": 0,
        "lords_count": 0,
        "regions_count": 0,
        "lands_count": 0,
        "shops_count": 0,
        "crops_count": 0,
    }
    try:
        conn = get_db_connection()
        cur = conn.cursor(dictionary=True)
        for table, key in [
            ("People", "people_count"),
            ("Lords", "lords_count"),
            ("Regions", "regions_count"),
            ("Lands", "lands_count"),
            ("Shops", "shops_count"),
            ("Crops", "crops_count"),
        ]:
            cur.execute(f"SELECT COUNT(*) AS c FROM {table}")
            stats[key] = cur.fetchone()["c"]
        cur.close()
        conn.close()
    except Error as e:
        flash(f"Database error: {e}", "error")

    return render_template("dashboard.html", stats=stats)


# ──────────────────────────────────────────────────────────────────────────────
# PEOPLE LIST  (search + filter)
# ──────────────────────────────────────────────────────────────────────────────

@app.route("/people")
def people_list():
    q = request.args.get("q", "").strip()
    social_class = request.args.get("social_class", "").strip()
    classes = ["Commoner", "Noble", "Royal", "Crown", "Slave", "Peasant"]
    people = []

    sql = """
        SELECT person_id, first_name, last_name, dob, gender, religion, social_class, lord_id
        FROM People
        WHERE 1=1
    """
    params = []

    if q:
        sql += " AND (first_name LIKE %s OR last_name LIKE %s)"
        like_q = f"%{q}%"
        params.extend([like_q, like_q])

    if social_class:
        sql += " AND social_class = %s"
        params.append(social_class)

    sql += " ORDER BY person_id DESC"

    try:
        conn = get_db_connection()
        cur = conn.cursor(dictionary=True)
        cur.execute(sql, params)
        people = cur.fetchall()
        cur.close()
        conn.close()
    except Error as e:
        flash(f"Database error: {e}", "error")

    return render_template(
        "people_list.html",
        people=people,
        q=q,
        social_class=social_class,
        classes=classes,
    )


# ──────────────────────────────────────────────────────────────────────────────
# ADD PERSON  (form)
# ──────────────────────────────────────────────────────────────────────────────

@app.route("/people/new", methods=["GET", "POST"])
def add_person():
    if request.method == "POST":
        first_name = request.form.get("first_name", "").strip()
        last_name = request.form.get("last_name", "").strip() or None
        dob = request.form.get("dob", "").strip()
        gender = request.form.get("gender", "").strip()
        religion = request.form.get("religion", "").strip() or None
        social_class = request.form.get("social_class", "Commoner").strip()
        father_id_raw = request.form.get("father_id", "").strip()
        lord_id_raw = request.form.get("lord_id", "").strip()

        father_id = int(father_id_raw) if father_id_raw else None
        lord_id = int(lord_id_raw) if lord_id_raw else None

        if not first_name or not dob or gender not in ("M", "F"):
            flash("Please fill in all required fields correctly.", "error")
            return redirect(url_for("add_person"))

        try:
            conn = get_db_connection()
            cur = conn.cursor()
            cur.execute(
                """
                INSERT INTO People
                    (first_name, last_name, dob, gender, religion, father_id, lord_id, social_class)
                VALUES (%s, %s, %s, %s, %s, %s, %s, %s)
                """,
                (first_name, last_name, dob, gender, religion, father_id, lord_id, social_class),
            )
            conn.commit()
            cur.close()
            conn.close()
            flash("Person added successfully!", "success")
            return redirect(url_for("people_list"))
        except Error as e:
            flash(f"Insert failed: {e}", "error")
            return redirect(url_for("add_person"))

    return render_template("person_form.html")


if __name__ == "__main__":
    debug_mode = os.getenv("FLASK_DEBUG", "0") == "1"
    app.run(host="127.0.0.1", port=5000, debug=debug_mode)
