# Persistent library index (SQLite): instant search across very large libraries, tags, duplicates.
import os, sqlite3, hashlib, threading, time

from . import scan
from .core import APP_DIR

DB = os.path.join(APP_DIR, "library.db")
SCHEMA = """
create table if not exists assets(path text primary key, root text, name text, kind text, ext text, is_dir int, preview text, mtime real, size int, folder text);
create index if not exists ix_root on assets(root);
create index if not exists ix_kind on assets(kind);
create table if not exists tags(path text, tag text, primary key(path, tag));
create index if not exists ix_tag on tags(tag);
create table if not exists meta(path text primary key, rating int default 0, note text default '');
"""


def connect():
    os.makedirs(APP_DIR, exist_ok=True)
    c = sqlite3.connect(DB, timeout=30)
    c.executescript(SCHEMA)
    return c


def _row_asset(r):
    a = scan.Asset.__new__(scan.Asset)
    a.path, a.name, a.kind, a.ext, a.is_dir, a.preview, a.mtime, a.size = r[0], r[2], r[3], r[4], bool(r[5]), r[6], r[7], r[8]
    return a


class Indexer(threading.Thread):
    """Re-indexes the given roots in the background. progress(root, count) / done(total) callbacks."""

    def __init__(self, roots, progress=None, done=None):
        super().__init__(daemon=True)
        self.roots, self.progress, self.done, self.stop = list(roots), progress, done, False

    def run(self):
        c = connect()
        total = 0
        for root in self.roots:
            if self.stop:
                break
            seen, batch, n = set(), [], 0
            for a in scan.list_folder(root, recursive=True, limit=500000):
                if self.stop:
                    break
                seen.add(a.path)
                batch.append((a.path, root, a.name, a.kind, a.ext, int(a.is_dir), a.preview, a.mtime, a.size, os.path.basename(os.path.dirname(a.path))))
                n += 1
                if len(batch) >= 500:
                    c.executemany("insert or replace into assets values(?,?,?,?,?,?,?,?,?,?)", batch)
                    c.commit()
                    batch = []
                    if self.progress:
                        self.progress(root, n)
            if batch:
                c.executemany("insert or replace into assets values(?,?,?,?,?,?,?,?,?,?)", batch)
            if not self.stop:  # drop files that no longer exist
                old = [r[0] for r in c.execute("select path from assets where root=?", (root,))]
                gone = [(p,) for p in old if p not in seen]
                c.executemany("delete from assets where path=?", gone)
            c.commit()
            total += n
            if self.progress:
                self.progress(root, n)
        c.close()
        if self.done:
            self.done(total)


def forget_root(root):
    c = connect()
    c.execute("delete from assets where root=?", (root,))
    c.commit()
    c.close()


def search(text="", kinds=None, root=None, folder=None, tag=None, limit=3000):
    c = connect()
    q, args = ["select a.* from assets a"], []
    where = []
    if tag:
        q.append("join tags t on t.path=a.path and t.tag=?")
        args.append(tag)
    for w in scan.query_words(text):
        where.append("(lower(a.name) like ? or lower(a.folder) like ? or a.path in (select path from tags where lower(tag) like ?))")
        args += ["%" + w + "%"] * 3
    if kinds:
        where.append("a.kind in (%s)" % ",".join("?" * len(kinds)))
        args += list(kinds)
    if root:
        where.append("a.root=?")
        args.append(root)
    if folder:
        where.append("(a.path like ? or a.path like ?)")
        args += [folder.rstrip("\\/") + "\\%", folder.rstrip("\\/") + "/%"]
    if where:
        q.append("where " + " and ".join(where))
    q.append("order by a.kind, lower(a.name) limit %d" % int(limit))
    rows = c.execute(" ".join(q), args).fetchall()
    c.close()
    return [_row_asset(r) for r in rows]


def count():
    c = connect()
    n = c.execute("select count(*) from assets").fetchone()[0]
    c.close()
    return n


# ---------------------------------------------------------------- tags
def tags_of(path):
    c = connect()
    t = [r[0] for r in c.execute("select tag from tags where path=? order by tag", (path,))]
    c.close()
    return t


def set_tags(paths, tags, add_only=False):
    tags = sorted({t.strip() for t in tags if t.strip()})
    c = connect()
    for p in paths:
        if not add_only:
            c.execute("delete from tags where path=?", (p,))
        c.executemany("insert or ignore into tags values(?,?)", [(p, t) for t in tags])
    c.commit()
    c.close()


def all_tags():
    c = connect()
    t = c.execute("select tag, count(*) from tags group by tag order by lower(tag)").fetchall()
    c.close()
    return t


def move_tags(old, new):
    c = connect()
    c.execute("update or ignore tags set path=? where path=?", (new, old))
    c.execute("update or ignore assets set path=?, name=? where path=?", (new, os.path.splitext(os.path.basename(new))[0], old))
    c.execute("update or ignore meta set path=? where path=?", (new, old))
    c.commit()
    c.close()


# ---------------------------------------------------------------- duplicates
def _quick_hash(path, chunk=1 << 20):
    h = hashlib.md5()
    try:
        size = os.path.getsize(path)
        with open(path, "rb") as f:
            h.update(f.read(chunk))
            if size > 2 * chunk:
                f.seek(-chunk, 2)
                h.update(f.read(chunk))
        h.update(str(size).encode())
        return h.hexdigest()
    except Exception:
        return ""


def duplicates(cancel=lambda: False, progress=None):
    """Groups of identical files (same size and same content signature)."""
    c = connect()
    rows = c.execute("select path, size from assets where is_dir=0 and size>0 and size in (select size from assets where is_dir=0 and size>0 group by size having count(*)>1) order by size").fetchall()
    c.close()
    by = {}
    for i, (p, s) in enumerate(rows):
        if cancel():
            break
        h = _quick_hash(p)
        if h:
            by.setdefault(h, []).append(p)
        if progress and i % 50 == 0:
            progress(i, len(rows))
    return [g for g in by.values() if len(g) > 1]


def find_file(basename):
    """A file with this exact name anywhere in the indexed libraries (first match)."""
    b = basename.lower()
    c = connect()
    r = c.execute("select path from assets where lower(path) like ? or lower(path) like ? limit 1", ("%\\" + b, "%/" + b)).fetchone()
    c.close()
    return r[0] if r and os.path.isfile(r[0]) else ""


# ---------------------------------------------------------------- ratings, notes, tag lookups (shared by the panel in 3ds Max and the app)
def get_meta(path):
    c = connect()
    r = c.execute("select rating, note from meta where path=?", (path,)).fetchone()
    c.close()
    return (int(r[0] or 0), r[1] or "") if r else (0, "")


def set_rating(paths, rating):
    c = connect()
    for p in paths:
        c.execute("insert into meta(path, rating, note) values(?,?,'') on conflict(path) do update set rating=excluded.rating", (p, int(rating)))
    c.commit()
    c.close()


def set_note(path, note):
    c = connect()
    c.execute("insert into meta(path, rating, note) values(?,0,?) on conflict(path) do update set note=excluded.note", (path, note or ""))
    c.commit()
    c.close()


def ratings(paths):
    """{path: rating} for the given paths (only rated ones)."""
    if not paths:
        return {}
    c = connect()
    out = {}
    paths = list(paths)
    for i in range(0, len(paths), 500):
        part = paths[i:i + 500]
        q = "select path, rating from meta where rating > 0 and path in (%s)" % ",".join("?" * len(part))
        for p, r in c.execute(q, part):
            out[p] = int(r)
    c.close()
    return out


def paths_with_tag(tag):
    c = connect()
    t = [r[0] for r in c.execute("select path from tags where tag=? order by path", (tag,))]
    c.close()
    return t


def paths_rated(min_rating=1):
    c = connect()
    t = [r[0] for r in c.execute("select path from meta where rating >= ? order by rating desc", (int(min_rating),))]
    c.close()
    return t
