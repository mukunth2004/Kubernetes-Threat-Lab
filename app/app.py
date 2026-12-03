import os
import socket

from flask import Flask, jsonify
import psycopg2

app = Flask(__name__)

def get_db():
    return psycopg2.connect(
        host="db",
        port=5432,
        user=os.environ["POSTGRES_USER"],
        password=os.environ["POSTGRES_PASSWORD"],
        dbname="postgres",
    )

# Create table on startup
with get_db() as conn:
    with conn.cursor() as cur:
        cur.execute(
            "CREATE TABLE IF NOT EXISTS visits (id SERIAL PRIMARY KEY, pod TEXT, ts TIMESTAMP DEFAULT now())"
        )
    conn.commit()

@app.route("/")
def index():
    pod = socket.gethostname()
    with get_db() as conn:
        with conn.cursor() as cur:
            cur.execute("INSERT INTO visits (pod) VALUES (%s)", (pod,))
            conn.commit()
            cur.execute("SELECT count(*) FROM visits")
            count = cur.fetchone()[0]
    return jsonify(message="shop API", pod=pod, total_visits=count)

@app.route("/health")
def health():
    return jsonify(status="ok")

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8000)