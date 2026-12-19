"""
Couche d'abstraction base de données : SQLite (développement local) / PostgreSQL (Supabase production).
Traduit de manière sûre les placeholders `?` -> `%s` hors chaînes littérales lorsque PostgreSQL est actif,
et garantit les lignes accessibles par nom de colonne (dict / sqlite3.Row).
"""
import hashlib
import hmac
import os
import sqlite3
from werkzeug.security import check_password_hash, generate_password_hash


def normalize_postgres_url(raw_url: str) -> str:
    url = (raw_url or "").strip()
    if url.startswith("postgres://"):
        url = "postgresql://" + url[len("postgres://"):]
    if url and "sslmode=" not in url and "localhost" not in url and "127.0.0.1" not in url:
        sep = "&" if "?" in url else "?"
        url = f"{url}{sep}sslmode=require"
    return url


def translate_qmark_to_percent_s(sql: str) -> str:
    """Remplace les paramètres `?` par `%s` en ignorant ceux contenus dans des chaînes SQL `'...'`."""
    out = []
    in_single = False
    i = 0
    n = len(sql)
    while i < n:
        ch = sql[i]
        if ch == "'":
            out.append(ch)
            if in_single and i + 1 < n and sql[i + 1] == "'":
                out.append("'")
                i += 2
                continue
            in_single = not in_single
        elif ch == "?" and not in_single:
            out.append("%s")
        else:
            out.append(ch)
        i += 1
    return "".join(out)


class CompatCursor:
    """Curseur compatible SQLite & psycopg2 supportant fetchone/fetchall par index ET par nom."""

    def __init__(self, raw_cursor, is_postgres: bool, dict_rows: bool):
        self._cur = raw_cursor
        self._is_postgres = is_postgres
        self._dict_rows = dict_rows
        self._columns = None

    def execute(self, sql: str, params=()):
        q = translate_qmark_to_percent_s(sql) if self._is_postgres else sql
        self._cur.execute(q, tuple(params) if params is not None else ())
        if self._is_postgres and self._cur.description:
            self._columns = [d[0] for d in self._cur.description]
        else:
            self._columns = None
        return self

    def executemany(self, sql: str, seq_of_params):
        q = translate_qmark_to_percent_s(sql) if self._is_postgres else sql
        self._cur.executemany(q, seq_of_params)
        return self

    def _wrap_row(self, row):
        if row is None:
            return None
        if self._is_postgres and self._dict_rows and self._columns is not None:
            return dict(zip(self._columns, row))
        return row

    def fetchone(self):
        return self._wrap_row(self._cur.fetchone())

    def fetchall(self):
        rows = self._cur.fetchall()
        if self._is_postgres and self._dict_rows and self._columns is not None:
            return [dict(zip(self._columns, r)) for r in rows]
        return rows

    def close(self):
        self._cur.close()

    @property
    def rowcount(self) -> int:
        return self._cur.rowcount


class CompatConnection:
    """Connexion unifiée SQLite / PostgreSQL."""

    def __init__(self, raw_conn, is_postgres: bool, dict_rows: bool = False):
        self._conn = raw_conn
        self.is_postgres = is_postgres
        self._dict_rows = dict_rows

    @property
    def row_factory(self):
        return sqlite3.Row if self._dict_rows else None

    @row_factory.setter
    def row_factory(self, value):
        self._dict_rows = value is not None
        if not self.is_postgres:
            self._conn.row_factory = sqlite3.Row if self._dict_rows else None

    def cursor(self):
        return CompatCursor(self._conn.cursor(), self.is_postgres, self._dict_rows)

    def commit(self):
        self._conn.commit()

    def rollback(self):
        self._conn.rollback()

    def close(self):
        self._conn.close()


def open_connection(database_url: str, sqlite_path: str, row_factory=None) -> CompatConnection:
    if database_url:
        import psycopg2

        pg_url = normalize_postgres_url(database_url)
        raw = psycopg2.connect(pg_url, connect_timeout=10)
        return CompatConnection(raw, is_postgres=True, dict_rows=(row_factory is not None))

    raw = sqlite3.connect(sqlite_path)
    raw.execute("PRAGMA foreign_keys = ON")
    if row_factory is not None:
        raw.row_factory = sqlite3.Row
    return CompatConnection(raw, is_postgres=False, dict_rows=(row_factory is not None))


def hash_password(password: str) -> str:
    """Hachage PBKDF2-HMAC-SHA256 salé par utilisateur."""
    return generate_password_hash(password, method="pbkdf2:sha256:600000")


def verify_password(password: str, stored_hash: str) -> bool:
    """Vérifie PBKDF2/scrypt ET reste compatible avec les anciens hash SHA-256 hex (dev local)."""
    if not stored_hash:
        return False
    if stored_hash.startswith(("pbkdf2:", "scrypt:")):
        return check_password_hash(stored_hash, password)
    if len(stored_hash) == 64:
        legacy = hashlib.sha256(password.encode("utf-8")).hexdigest()
        return hmac.compare_digest(legacy, stored_hash)
    return False
