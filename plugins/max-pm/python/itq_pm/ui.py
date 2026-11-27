# ITQAN Project Manager — dockable panel for 3ds Max (PySide6).
import os, sys, subprocess
from PySide6 import QtCore, QtGui, QtWidgets

from . import core, scan, thumbs, maxops, index, __version__
from .i18n import Tr

try:
    from qtmax import GetQMaxMainWindow
except Exception:
    GetQMaxMainWindow = None
try:
    import pymxs
except Exception:
    pymxs = None

_instance = None
KIND_KEYS = [("", "all"), ("model", "t_model"), ("material", "t_material"), ("map", "t_map"), ("hdri", "t_hdri"), ("ies", "t_ies"), ("scene", "t_scene"), ("matlib", "t_matlib")]


# ---------------------------------------------------------------- background work
class _Sig(QtCore.QObject):
    thumb = QtCore.Signal(str, QtGui.QImage)
    listed = QtCore.Signal(int, list)


class ThumbJob(QtCore.QRunnable):
    def __init__(self, asset, sig):
        super().__init__()
        self.asset, self.sig = asset, sig

    def run(self):
        try:
            img = thumbs.make_thumb(self.asset)
        except Exception:
            img = None
        self.sig.thumb.emit(self.asset.path, img if img is not None else QtGui.QImage())


class ListJob(QtCore.QRunnable):
    def __init__(self, token, fn, sig):
        super().__init__()
        self.token, self.fn, self.sig = token, fn, sig

    def run(self):
        try:
            res = self.fn()
        except Exception:
            res = []
        self.sig.listed.emit(self.token, res)


def human(n):
    """File size as text, isolated so it reads correctly inside Arabic lines."""
    n = float(n or 0)
    for u in ("B", "KB", "MB", "GB"):
        if n < 1024 or u == "GB":
            t = ("%d %s" % (n, u)) if u == "B" else ("%.1f %s" % (n, u))
            return "\u2066" + t + "\u2069"
        n /= 1024.0


def _square(img, size):
    """Fits any image into a square card so names line up in the grid."""
    sc = img.scaled(size, size, QtCore.Qt.KeepAspectRatio, QtCore.Qt.SmoothTransformation)
    pm = QtGui.QPixmap(size, size)
    pm.fill(QtCore.Qt.transparent)
    p = QtGui.QPainter(pm)
    p.setRenderHint(QtGui.QPainter.Antialiasing)
    path = QtGui.QPainterPath()
    x, y = (size - sc.width()) / 2.0, (size - sc.height()) / 2.0
    path.addRoundedRect(QtCore.QRectF(x, y, sc.width(), sc.height()), 6, 6)
    p.setClipPath(path)
    p.drawImage(QtCore.QPointF(x, y), sc)
    p.end()
    return pm


# ---------------------------------------------------------------- model
class AssetModel(QtCore.QAbstractListModel):
    def __init__(self, parent=None):
        super().__init__(parent)
        self.assets = []
        self.pix = {}
        self.pending = set()
        self.size = 128
        self.sig = _Sig()
        self.sig.thumb.connect(self._on_thumb)
        self.pool = QtCore.QThreadPool()
        self.pool.setMaxThreadCount(max(2, min(6, QtCore.QThread.idealThreadCount())))
        self.placeholder = {}
        self.favs = set()
        self.ratings = {}
        self.list_mode = False
        self.kind_label = {}
        self.by_path = {}
        # thumbnails only 3ds Max can read (HDR, EXR, PSD…) are made on the main thread, one at a time
        self.max_queue = []
        self.max_timer = QtCore.QTimer(self)
        self.max_timer.setInterval(40)
        self.max_timer.timeout.connect(self._max_step)

    def set_assets(self, assets):
        self.beginResetModel()
        self.assets = assets
        self.by_path = {a.path: a for a in assets}
        self.max_queue = []
        self.endResetModel()

    def _max_step(self):
        if not self.max_queue:
            self.max_timer.stop()
            return
        a = self.max_queue.pop(0)
        img = thumbs.max_thumb(a)
        if img is None or img.isNull():
            self.pix[a.path] = self._place(a)
            self._changed(a.path)
        else:
            self._on_thumb(a.path, img)

    def set_size(self, s):
        self.size = s
        self.pix.clear()
        self.placeholder.clear()
        self.layoutChanged.emit()

    def rowCount(self, parent=QtCore.QModelIndex()):
        return 0 if parent.isValid() else len(self.assets)

    def _place(self, a):
        k = (a.kind, a.ext)
        if k not in self.placeholder:
            self.placeholder[k] = QtGui.QPixmap.fromImage(thumbs.type_icon(a.kind, a.ext, self.size))
        return self.placeholder[k]

    def data(self, idx, role=QtCore.Qt.DisplayRole):
        if not idx.isValid() or idx.row() >= len(self.assets):
            return None
        a = self.assets[idx.row()]
        if role == QtCore.Qt.DisplayRole:
            name = ("♥ " if a.path in self.favs else "") + a.name
            r = self.ratings.get(a.path, 0)
            if self.list_mode:
                extra = [self.kind_label.get(a.kind, a.kind)]
                if a.size:
                    extra.append(human(a.size))
                if r:
                    extra.append("★" * r)
                return name + "    " + "  ·  ".join(extra)
            return ("★%d  " % r if r else "") + name
        if role == QtCore.Qt.DecorationRole:
            p = self.pix.get(a.path)
            if p is None:
                if a.path not in self.pending:
                    self.pending.add(a.path)
                    self.pool.start(ThumbJob(a, self.sig))
                return self._place(a)
            return p
        if role == QtCore.Qt.ToolTipRole:
            return a.path
        if role == QtCore.Qt.UserRole:
            return a
        return None

    def _changed(self, path):
        for i, a in enumerate(self.assets):
            if a.path == path:
                ix = self.index(i)
                self.dataChanged.emit(ix, ix, [QtCore.Qt.DecorationRole])
                break

    def _on_thumb(self, path, img):
        self.pending.discard(path)
        if img.isNull():
            a = self.by_path.get(path)
            if a is None:
                return
            if pymxs is not None and thumbs.needs_max(a):
                if a not in self.max_queue:
                    self.max_queue.append(a)
                    self.max_timer.start()
            else:
                self.pix[path] = self._place(a)
                self._changed(path)
            return
        self.pix[path] = _square(img, self.size)
        self._changed(path)

    def flags(self, idx):
        f = super().flags(idx)
        return f | QtCore.Qt.ItemIsDragEnabled if idx.isValid() else f

    def mimeTypes(self):
        return ["text/uri-list"]

    def mimeData(self, idxs):
        md = QtCore.QMimeData()
        md.setUrls([QtCore.QUrl.fromLocalFile(self.assets[i.row()].path) for i in idxs if i.isValid()])
        return md


# ---------------------------------------------------------------- activation dialog
class ActivateDialog(QtWidgets.QDialog):
    def __init__(self, settings, tr, reason="", parent=None):
        super().__init__(parent)
        self.settings, self.tr = settings, tr
        self.setWindowTitle(tr("act_title"))
        self.setLayoutDirection(QtCore.Qt.RightToLeft if tr.rtl else QtCore.Qt.LeftToRight)
        self.setMinimumWidth(420)
        lay = QtWidgets.QVBoxLayout(self)
        t = QtWidgets.QLabel(tr("act_text"))
        t.setWordWrap(True)
        lay.addWidget(t)
        known = tr("lic_" + reason) if reason else ""
        self.msg = QtWidgets.QLabel("" if reason in ("", "no_code") else (known if known != "lic_" + reason else reason))
        self.msg.setStyleSheet("color:#dc2626")
        self.msg.setWordWrap(True)
        self.code = QtWidgets.QLineEdit()
        self.code.setPlaceholderText("ITQ-XXXX-XXXX-XXXX")
        self.code.setLayoutDirection(QtCore.Qt.LeftToRight)
        lay.addWidget(self.code)
        lay.addWidget(self.msg)
        row = QtWidgets.QHBoxLayout()
        b1 = QtWidgets.QPushButton(tr("activate"))
        b1.setDefault(True)
        b2 = QtWidgets.QPushButton(tr("subscribe"))
        row.addWidget(b1)
        row.addWidget(b2)
        row.addStretch(1)
        lay.addLayout(row)
        b1.clicked.connect(self._activate)
        b2.clicked.connect(lambda: QtGui.QDesktopServices.openUrl(QtCore.QUrl(core.SITE.rstrip("/") + "/#/subscribe?tool=" + core.TOOL_ID)))

    def _activate(self):
        c = self.code.text().strip()
        if len(c) < 8:
            return
        QtWidgets.QApplication.setOverrideCursor(QtCore.Qt.WaitCursor)
        try:
            ok, err = core.activate(self.settings, c)
        finally:
            QtWidgets.QApplication.restoreOverrideCursor()
        if ok:
            self.accept()
        else:
            key = "lic_" + err
            self.msg.setText(self.tr(key) if self.tr(key) != key else err)


# ---------------------------------------------------------------- details pane
class DetailsPane(QtWidgets.QWidget):
    """Large preview, file facts, rating, tags and a private note for the selected asset."""
    changed = QtCore.Signal()

    def __init__(self, tr, parent=None):
        super().__init__(parent)
        self.tr = tr
        self.asset = None
        self.paths = []
        lay = QtWidgets.QVBoxLayout(self)
        lay.setContentsMargins(4, 0, 0, 0)
        self.pic = QtWidgets.QLabel()
        self.pic.setAlignment(QtCore.Qt.AlignCenter)
        self.pic.setMinimumHeight(170)
        self.pic.setStyleSheet("background:rgba(127,127,127,0.12);border-radius:6px")
        lay.addWidget(self.pic)
        self.name = QtWidgets.QLabel(tr("no_sel"))
        self.name.setWordWrap(True)
        f = self.name.font()
        f.setBold(True)
        self.name.setFont(f)
        lay.addWidget(self.name)
        form = QtWidgets.QFormLayout()
        form.setLabelAlignment(QtCore.Qt.AlignLeft)
        self.f_type, self.f_size, self.f_date, self.f_res = (QtWidgets.QLabel() for _ in range(4))
        self.f_path = QtWidgets.QLabel()
        self.f_path.setWordWrap(True)
        self.f_path.setTextInteractionFlags(QtCore.Qt.TextSelectableByMouse)
        self.f_path.setLayoutDirection(QtCore.Qt.LeftToRight)
        self.f_path.setStyleSheet("color:#888;font-size:11px")
        for key, w in (("d_type", self.f_type), ("d_size", self.f_size), ("d_date", self.f_date), ("d_res", self.f_res)):
            form.addRow(tr(key) + ":", w)
        lay.addLayout(form)
        lay.addWidget(self.f_path)
        # rating
        rl = QtWidgets.QHBoxLayout()
        rl.addWidget(QtWidgets.QLabel(tr("rating") + ":"))
        self.stars = []
        for i in range(1, 6):
            b = QtWidgets.QToolButton()
            b.setText("☆")
            b.setAutoRaise(True)
            b.clicked.connect(lambda _=False, n=i: self._rate(n))
            self.stars.append(b)
            rl.addWidget(b)
        rl.addStretch(1)
        lay.addLayout(rl)
        lay.addWidget(QtWidgets.QLabel(tr("tags") + ":"))
        self.tags = QtWidgets.QLineEdit()
        self.tags.setPlaceholderText(tr("tags_ph"))
        self.tags.editingFinished.connect(self._save_tags)
        lay.addWidget(self.tags)
        lay.addWidget(QtWidgets.QLabel(tr("note") + ":"))
        self.note = QtWidgets.QPlainTextEdit()
        self.note.setPlaceholderText(tr("note_ph"))
        self.note.setMaximumHeight(70)
        self.note.installEventFilter(self)
        lay.addWidget(self.note)
        self.actions = QtWidgets.QHBoxLayout()
        lay.addLayout(self.actions)
        lay.addStretch(1)
        self._enable(False)

    def eventFilter(self, obj, ev):
        if obj is self.note and ev.type() == QtCore.QEvent.FocusOut:
            self._save_note()
        return False

    def _enable(self, on):
        for w in [self.tags, self.note] + self.stars:
            w.setEnabled(on)

    def show_assets(self, assets, pixmap=None):
        self._save_note()
        self.paths = [a.path for a in assets]
        self.asset = assets[0] if assets else None
        tr = self.tr
        if not assets:
            self.name.setText(tr("no_sel"))
            for w in (self.f_type, self.f_size, self.f_date, self.f_res, self.f_path):
                w.setText("")
            self.pic.clear()
            self.tags.setText("")
            self.note.setPlainText("")
            self._show_rating(0)
            self._enable(False)
            return
        self._enable(True)
        a = self.asset
        if len(assets) > 1:
            self.name.setText("\u2066%d ×\u2069  %s" % (len(assets), a.name))
            self.f_size.setText(human(sum(x.size for x in assets)))
        else:
            self.name.setText(a.name)
            self.f_size.setText(human(a.size) if a.size else ("—" if not a.is_dir else self._dir_info(a.path)))
        self.f_type.setText(tr("t_" + a.kind) + ("  \u2066(%s)\u2069" % a.ext if a.ext else ""))
        self.f_date.setText("\u2066" + QtCore.QDateTime.fromSecsSinceEpoch(int(a.mtime or 0)).toString("yyyy-MM-dd  hh:mm") + "\u2069" if a.mtime else "—")
        self.f_res.setText(self._resolution(a))
        self.f_path.setText(a.path)
        if pixmap is not None:
            self.pic.setPixmap(pixmap.scaled(240, 170, QtCore.Qt.KeepAspectRatio, QtCore.Qt.SmoothTransformation))
        else:
            self.pic.clear()
        try:
            self.tags.setText(", ".join(index.tags_of(a.path)))
            r, note = index.get_meta(a.path)
        except Exception:
            r, note = 0, ""
        self.note.setPlainText(note)
        self._show_rating(r)

    def _dir_info(self, path):
        n, size = 0, 0
        for root, _, files in os.walk(path):
            for f in files:
                n += 1
                try:
                    size += os.path.getsize(os.path.join(root, f))
                except Exception:
                    pass
            if n > 2000:
                break
        return "%s  ·  %d %s" % (human(size), n, self.tr("d_files"))

    def _resolution(self, a):
        src = a.preview if a.kind in ("model", "material") else a.path
        if not src or not os.path.isfile(src):
            return "—"
        low = src.lower()
        if low.endswith(".hdr"):
            try:
                with open(src, "rb") as f:
                    head = f.read(4096)
                for line in head.split(b"\n"):
                    p = line.split()
                    if len(p) == 4 and p[0] in (b"-Y", b"+Y"):
                        return "\u2066%s × %s\u2069" % (p[3].decode(), p[1].decode())
            except Exception:
                pass
            return "—"
        s = QtGui.QImageReader(src).size()
        return "\u2066%d × %d\u2069" % (s.width(), s.height()) if s.isValid() else "—"

    def _show_rating(self, r):
        for i, b in enumerate(self.stars):
            b.setText("★" if i < r else "☆")
            b.setStyleSheet("color:#f59e0b;font-size:15px" if i < r else "color:#999;font-size:15px")
        self._rating = r

    def _rate(self, n):
        if not self.paths:
            return
        n = 0 if n == getattr(self, "_rating", 0) else n  # clicking the same star clears it
        index.set_rating(self.paths, n)
        self._show_rating(n)
        self.changed.emit()

    def _save_tags(self):
        if not self.paths:
            return
        tags = [t for t in self.tags.text().replace("،", ",").split(",")]
        index.set_tags(self.paths, tags)
        self.changed.emit()

    def _save_note(self):
        if self.asset is not None and self.note.document().isModified():
            index.set_note(self.asset.path, self.note.toPlainText())
            self.note.document().setModified(False)


# ---------------------------------------------------------------- main panel
class PMWidget(QtWidgets.QWidget):
    def __init__(self, settings, parent=None):
        super().__init__(parent)
        self.s = settings
        self.tr = Tr(settings.get("lang", "ar"))
        self.sig = _Sig()
        self.sig.listed.connect(self._on_listed)
        self.token = 0
        self.pool = QtCore.QThreadPool()
        self.pool.setMaxThreadCount(1)
        self.current = ("", "")  # (mode, arg) mode: folder | favorites | recent | rated | tag | coll
        self.refs = []
        self._build()

    # ---------- layout
    def _build(self):
        tr = self.tr
        self.setLayoutDirection(QtCore.Qt.RightToLeft if tr.rtl else QtCore.Qt.LeftToRight)
        root = QtWidgets.QVBoxLayout(self)
        root.setContentsMargins(4, 4, 4, 4)
        self.tabs = QtWidgets.QTabWidget()
        root.addWidget(self.tabs)
        self.tabs.addTab(self._library_tab(), tr("library"))
        self.tabs.addTab(self._scene_tab(), tr("scene").replace("&", "&&"))
        foot = QtWidgets.QHBoxLayout()
        lic = self.s.get("licence", {}) or {}
        who = lic.get("name") or core.LIC_NAME
        iso = lambda t: "\u2066" + t + "\u2069"
        self.footer = QtWidgets.QLabel((tr("licensed_to") + iso(who) + "  ·  " if who else "") + iso("v" + __version__) + "  ·  " + iso("3ds Max 2025 – 2027"))
        self.footer.setStyleSheet("color:#888;font-size:11px")
        langb = QtWidgets.QToolButton()
        langb.setText(tr("lang"))
        langb.clicked.connect(self._toggle_lang)
        menu = QtWidgets.QToolButton()
        menu.setText("⋯")
        menu.setPopupMode(QtWidgets.QToolButton.InstantPopup)
        m = QtWidgets.QMenu(menu)
        m.addAction(tr("add_lib"), self._add_root)
        m.addAction(tr("new_coll"), self._new_collection)
        m.addSeparator()
        m.addAction(tr("logout"), self._logout)
        menu.setMenu(m)
        foot.addWidget(self.footer, 1)
        foot.addWidget(langb)
        foot.addWidget(menu)
        root.addLayout(foot)

    def _library_tab(self):
        tr = self.tr
        w = QtWidgets.QWidget()
        lay = QtWidgets.QVBoxLayout(w)
        lay.setContentsMargins(0, 4, 0, 0)
        top = QtWidgets.QHBoxLayout()
        self.search = QtWidgets.QLineEdit()
        self.search.setPlaceholderText(tr("search"))
        self.search.setClearButtonEnabled(True)
        self.kind = QtWidgets.QComboBox()
        for k, label in KIND_KEYS:
            self.kind.addItem(tr(label), k)
        top.addWidget(self.search, 1)
        top.addWidget(self.kind)
        lay.addLayout(top)
        bar = QtWidgets.QHBoxLayout()
        self.sub = QtWidgets.QCheckBox(tr("subfolders"))
        self.sub.setChecked(bool(self.s.get("subfolders")))
        self.sort = QtWidgets.QComboBox()
        self.sort.setToolTip(tr("sort"))
        for key in ("name", "date", "size", "kind", "rating"):
            self.sort.addItem(tr("s_" + key), key)
        self.sort.setCurrentIndex(max(0, self.sort.findData(self.s.get("sort", "name"))))
        self.viewb = QtWidgets.QToolButton()
        self.viewb.setCheckable(True)
        self.viewb.setChecked(self.s.get("view") == "list")
        self.viewb.setText("☰")
        self.viewb.setToolTip(tr("v_list") + " / " + tr("v_grid"))
        self.slider = QtWidgets.QSlider(QtCore.Qt.Horizontal)
        self.slider.setRange(64, 256)
        self.slider.setValue(int(self.s.get("thumb", 128)))
        self.slider.setFixedWidth(80)
        self.slider.setToolTip(tr("size"))
        self.detb = QtWidgets.QToolButton()
        self.detb.setCheckable(True)
        self.detb.setChecked(bool(self.s.get("details", True)))
        self.detb.setText("ⓘ")
        self.detb.setToolTip(tr("details"))
        addb = QtWidgets.QToolButton()
        addb.setText("+")
        addb.setToolTip(tr("add_lib"))
        addb.clicked.connect(self._add_root)
        bar.addWidget(self.sub)
        bar.addStretch(1)
        bar.addWidget(QtWidgets.QLabel(tr("sort") + ":"))
        bar.addWidget(self.sort)
        bar.addWidget(self.viewb)
        bar.addWidget(self.slider)
        bar.addWidget(self.detb)
        bar.addWidget(addb)
        lay.addLayout(bar)

        split = QtWidgets.QSplitter(QtCore.Qt.Horizontal)
        self.tree = QtWidgets.QTreeWidget()
        self.tree.setHeaderHidden(True)
        self.tree.setMinimumWidth(140)
        self.tree.setContextMenuPolicy(QtCore.Qt.CustomContextMenu)
        self.model = AssetModel(self)
        self.model.favs = set(self.s["favorites"])
        self.model.kind_label = {k: tr(lab) for k, lab in KIND_KEYS if k}
        self.model.set_size(self.slider.value())
        self.view = QtWidgets.QListView()
        self.view.setModel(self.model)
        self.view.setResizeMode(QtWidgets.QListView.Adjust)
        self.view.setMovement(QtWidgets.QListView.Static)
        self.view.setUniformItemSizes(True)
        self.view.setWordWrap(True)
        self.view.setSelectionMode(QtWidgets.QAbstractItemView.ExtendedSelection)
        self.view.setDragEnabled(True)
        self.view.setDragDropMode(QtWidgets.QAbstractItemView.DragOnly)
        self.view.setContextMenuPolicy(QtCore.Qt.CustomContextMenu)
        self.view.setSpacing(4)
        self.details = DetailsPane(tr)
        self.details.setMinimumWidth(200)
        self.details.changed.connect(self._meta_changed)
        split.addWidget(self.tree)
        split.addWidget(self.view)
        split.addWidget(self.details)
        split.setStretchFactor(1, 1)
        split.setSizes([170, 480, 230])
        self.details.setVisible(self.detb.isChecked())
        lay.addWidget(split, 1)
        self.status = QtWidgets.QLabel("")
        self.status.setStyleSheet("color:#888")
        lay.addWidget(self.status)
        self._apply_view()

        self._fill_tree()
        self.tree.currentItemChanged.connect(self._on_tree)
        self.tree.itemExpanded.connect(self._expand)
        self.tree.customContextMenuRequested.connect(self._tree_menu)
        self.view.doubleClicked.connect(lambda ix: self._insert([ix.data(QtCore.Qt.UserRole)]))
        self.view.customContextMenuRequested.connect(self._item_menu)
        self.view.selectionModel().selectionChanged.connect(lambda *_: self._on_selection())
        self.kind.currentIndexChanged.connect(lambda *_: self._reload())
        self.sub.toggled.connect(self._on_sub)
        self.slider.valueChanged.connect(self._on_size)
        self.sort.currentIndexChanged.connect(self._on_sort)
        self.viewb.toggled.connect(self._on_view)
        self.detb.toggled.connect(self._on_details)
        self._search_timer = QtCore.QTimer(self)
        self._search_timer.setSingleShot(True)
        self._search_timer.setInterval(400)
        self._search_timer.timeout.connect(self._reload)
        self.search.textChanged.connect(lambda *_: self._search_timer.start())
        # keyboard
        for key, fn in (("Return", lambda: self._insert(self._selected())), ("Enter", lambda: self._insert(self._selected())),
                        ("Ctrl+F", lambda: (self.search.setFocus(), self.search.selectAll())), ("F2", self._rename_selected),
                        ("Ctrl+D", lambda: self._fav(self._selected())), ("Ctrl+Shift+C", self._copy_paths)):
            sc = QtGui.QShortcut(QtGui.QKeySequence(key), self.view if key not in ("Ctrl+F",) else w)
            sc.setContext(QtCore.Qt.WidgetWithChildrenShortcut)
            sc.activated.connect(fn)
        for n in range(6):
            sc = QtGui.QShortcut(QtGui.QKeySequence(str(n)), self.view)
            sc.setContext(QtCore.Qt.WidgetShortcut)
            sc.activated.connect(lambda n=n: self._rate_selected(n))
        last = self.s.get("last_root") or (self.s["roots"][0] if self.s["roots"] else "")
        self._select_path(last)
        if not self.s["roots"]:
            self.status.setText(tr("empty"))
        return w

    def _scene_tab(self):
        tr = self.tr
        outer = QtWidgets.QScrollArea()
        outer.setWidgetResizable(True)
        outer.setFrameShape(QtWidgets.QFrame.NoFrame)
        w = QtWidgets.QWidget()
        outer.setWidget(w)
        lay = QtWidgets.QVBoxLayout(w)
        # project
        pr = QtWidgets.QGroupBox(tr("project"))
        pl = QtWidgets.QVBoxLayout(pr)
        r1 = QtWidgets.QHBoxLayout()
        self.proj = QtWidgets.QComboBox()
        self.proj.setEditable(False)
        self.proj.setLayoutDirection(QtCore.Qt.LeftToRight)
        self.proj.setSizeAdjustPolicy(QtWidgets.QComboBox.AdjustToMinimumContentsLengthWithIcon)
        self._fill_projects()
        self.proj.activated.connect(self._pick_project)
        b_set = QtWidgets.QPushButton(tr("set_project"))
        b_make = QtWidgets.QPushButton(tr("make_project"))
        b_open = QtWidgets.QToolButton()
        b_open.setText("📂")
        b_open.setToolTip(tr("open_folder"))
        b_set.clicked.connect(lambda: self._set_project(False))
        b_make.clicked.connect(lambda: self._set_project(True))
        b_open.clicked.connect(lambda: self.s.get("project_dir") and _explore(self.s["project_dir"]))
        r1.addWidget(self.proj, 1)
        r1.addWidget(b_open)
        pl.addLayout(r1)
        r2 = QtWidgets.QHBoxLayout()
        r2.addWidget(b_set)
        r2.addWidget(b_make)
        r2.addStretch(1)
        pl.addLayout(r2)
        r3 = QtWidgets.QHBoxLayout()
        for key, fn in (("save_proj", self._save_to_project), ("inc_save", self._inc_save), ("render_out", self._render_out)):
            b = QtWidgets.QPushButton(tr(key))
            b.clicked.connect(fn)
            r3.addWidget(b)
        r3.addStretch(1)
        pl.addLayout(r3)
        lay.addWidget(pr)
        # scene info
        sg = QtWidgets.QGroupBox(tr("stats"))
        sl = QtWidgets.QGridLayout(sg)
        self.stat_lbl = {}
        keys = ("objects", "geometry", "faces", "verts", "lights", "cameras", "materials", "hidden", "xrefs", "units", "renderer", "size")
        for i, k in enumerate(keys):
            name = QtWidgets.QLabel(tr("st_" + k) + ":")
            name.setStyleSheet("color:#888")
            val = QtWidgets.QLabel("—")
            val.setTextInteractionFlags(QtCore.Qt.TextSelectableByMouse)
            self.stat_lbl[k] = val
            sl.addWidget(name, i // 3, (i % 3) * 2)
            sl.addWidget(val, i // 3, (i % 3) * 2 + 1)
        self.stat_file = QtWidgets.QLabel("")
        self.stat_file.setStyleSheet("color:#888;font-size:11px")
        self.stat_file.setLayoutDirection(QtCore.Qt.LeftToRight)
        self.stat_file.setWordWrap(True)
        sl.addWidget(self.stat_file, 4, 0, 1, 5)
        rb = QtWidgets.QToolButton()
        rb.setText("⟳")
        rb.setToolTip(tr("refresh"))
        rb.clicked.connect(self._stats)
        sl.addWidget(rb, 4, 5)
        lay.addWidget(sg)
        # files
        mg = QtWidgets.QGroupBox(tr("files_title"))
        ml = QtWidgets.QVBoxLayout(mg)
        row = QtWidgets.QHBoxLayout()
        for key, fn in (("scan", self._scan), ("relink", self._relink), ("collect", self._collect), ("b_archive", self._archive)):
            b = QtWidgets.QPushButton(tr(key))
            b.clicked.connect(fn)
            row.addWidget(b)
        row.addStretch(1)
        ml.addLayout(row)
        row2 = QtWidgets.QHBoxLayout()
        self.ffilter = QtWidgets.QComboBox()
        for key in ("f_all", "f_missing", "f_outside"):
            self.ffilter.addItem(tr(key), key)
        self.ffilter.currentIndexChanged.connect(lambda *_: self._fill_files())
        b_sel = QtWidgets.QPushButton(tr("b_select"))
        b_sel.clicked.connect(self._select_users)
        tools = QtWidgets.QToolButton()
        tools.setText(tr("b_more") + " ▾")
        tools.setPopupMode(QtWidgets.QToolButton.InstantPopup)
        tm = QtWidgets.QMenu(tools)
        tm.addAction(tr("b_repath"), self._repath)
        tm.addAction(tr("b_rel"), lambda: self._path_op("rel"))
        tm.addAction(tr("b_abs"), lambda: self._path_op("abs"))
        tm.addAction(tr("b_strip"), lambda: self._path_op("strip"))
        tm.addSeparator()
        tm.addAction(tr("a_explorer"), self._open_file_folder)
        tm.addAction(tr("a_copy"), lambda: QtWidgets.QApplication.clipboard().setText("\n".join(r["found"] or r["path"] for r in self._sel_refs(all_if_none=True))))
        tools.setMenu(tm)
        row2.addWidget(self.ffilter)
        row2.addWidget(b_sel)
        row2.addWidget(tools)
        row2.addStretch(1)
        ml.addLayout(row2)
        self.files = QtWidgets.QTreeWidget()
        self.files.setHeaderLabels([tr("col_file"), tr("col_type"), tr("col_used"), tr("col_size"), tr("col_state")])
        self.files.setRootIsDecorated(False)
        self.files.setSelectionMode(QtWidgets.QAbstractItemView.ExtendedSelection)
        self.files.setSortingEnabled(True)
        self.files.setColumnWidth(0, 280)
        self.files.setColumnWidth(1, 50)
        self.files.setMinimumHeight(220)
        self.files.itemDoubleClicked.connect(lambda it, _c: self._select_users([it.data(0, QtCore.Qt.UserRole)]))
        ml.addWidget(self.files, 1)
        self.scene_status = QtWidgets.QLabel("")
        ml.addWidget(self.scene_status)
        lay.addWidget(mg, 1)
        return outer

    # ---------- tree
    def _fill_tree(self):
        tr = self.tr
        self.tree.clear()
        self.n_libs = QtWidgets.QTreeWidgetItem([tr("libraries")])
        self.n_fav = QtWidgets.QTreeWidgetItem(["♥ " + tr("favorites")])
        self.n_rec = QtWidgets.QTreeWidgetItem(["⟲ " + tr("recent")])
        self.n_top = QtWidgets.QTreeWidgetItem(["★ " + tr("top_rated")])
        self.n_coll = QtWidgets.QTreeWidgetItem(["▣ " + tr("collections")])
        self.n_tags = QtWidgets.QTreeWidgetItem(["# " + tr("tags")])
        for n, mode in ((self.n_libs, "libs"), (self.n_fav, "favorites"), (self.n_rec, "recent"), (self.n_top, "rated"),
                        (self.n_coll, "colls"), (self.n_tags, "tags")):
            n.setData(0, QtCore.Qt.UserRole, (mode, ""))
            self.tree.addTopLevelItem(n)
        for r in self.s["roots"]:
            self._add_folder_item(self.n_libs, r, os.path.basename(r.rstrip("\\/")) or r)
        self.n_libs.setExpanded(True)
        self._fill_collections()
        self._fill_tags()

    def _fill_collections(self):
        self.n_coll.takeChildren()
        for name in sorted(self.s["collections"], key=str.lower):
            it = QtWidgets.QTreeWidgetItem(["%s  (%d)" % (name, len(self.s["collections"][name]))])
            it.setData(0, QtCore.Qt.UserRole, ("coll", name))
            self.n_coll.addChild(it)

    def _fill_tags(self):
        self.n_tags.takeChildren()
        try:
            tags = index.all_tags()
        except Exception:
            tags = []
        for t, c in tags:
            it = QtWidgets.QTreeWidgetItem(["%s  (%d)" % (t, c)])
            it.setData(0, QtCore.Qt.UserRole, ("tag", t))
            self.n_tags.addChild(it)

    def _add_folder_item(self, parent, path, label=None):
        it = QtWidgets.QTreeWidgetItem([label or os.path.basename(path)])
        it.setData(0, QtCore.Qt.UserRole, ("folder", path))
        it.setToolTip(0, path)
        it.setChildIndicatorPolicy(QtWidgets.QTreeWidgetItem.ShowIndicator)
        parent.addChild(it)
        return it

    def _expand(self, it):
        mode, path = it.data(0, QtCore.Qt.UserRole) or ("", "")
        if mode != "folder" or it.childCount():
            return
        subs = scan.subfolders(path)
        for p in subs:
            self._add_folder_item(it, p)
        if not subs:
            it.setChildIndicatorPolicy(QtWidgets.QTreeWidgetItem.DontShowIndicator)

    def _select_path(self, path):
        if not path:
            return
        for i in range(self.n_libs.childCount()):
            it = self.n_libs.child(i)
            if it.data(0, QtCore.Qt.UserRole)[1] == path:
                self.tree.setCurrentItem(it)
                return

    def _on_tree(self, it, _prev=None):
        if not it:
            return
        mode, path = it.data(0, QtCore.Qt.UserRole) or ("", "")
        if mode in ("libs", "colls", "tags"):
            it.setExpanded(True)
            return
        self.current = (mode, path)
        if mode == "folder":
            top = it
            while top.parent() and top.parent() is not self.n_libs:
                top = top.parent()
            self.s["last_root"] = top.data(0, QtCore.Qt.UserRole)[1]
            self.s.save()
        self._reload()

    def _tree_menu(self, pos):
        it = self.tree.itemAt(pos)
        tr = self.tr
        m = QtWidgets.QMenu(self)
        m.addAction(tr("add_lib"), self._add_root)
        m.addAction(tr("new_coll"), self._new_collection)
        data = (it.data(0, QtCore.Qt.UserRole) if it else None) or ("", "")
        if it and it.parent() is self.n_libs:
            m.addAction(tr("remove_lib"), lambda: self._remove_root(data[1]))
        if data[0] == "folder":
            m.addAction(tr("a_explorer"), lambda: _explore(data[1]))
        if data[0] == "coll":
            m.addSeparator()
            m.addAction(tr("ren_coll"), lambda: self._rename_collection(data[1]))
            m.addAction(tr("del_coll"), lambda: self._delete_collection(data[1]))
        m.exec(self.tree.viewport().mapToGlobal(pos))

    def _add_root(self):
        d = QtWidgets.QFileDialog.getExistingDirectory(self, self.tr("add_lib"))
        if not d:
            return
        d = os.path.normpath(d)
        if d not in self.s["roots"]:
            self.s["roots"].append(d)
            self.s.save()
            self._add_folder_item(self.n_libs, d, os.path.basename(d) or d)
        self._select_path(d)

    def _remove_root(self, path):
        if path in self.s["roots"]:
            self.s["roots"].remove(path)
            self.s.save()
        self._fill_tree()

    # ---------- collections
    def _ask(self, label, text=""):
        v, ok = QtWidgets.QInputDialog.getText(self, self.tr("title"), label, QtWidgets.QLineEdit.Normal, text)
        return v.strip() if ok else ""

    def _new_collection(self, paths=None):
        name = self._ask(self.tr("coll_name"))
        if not name:
            return ""
        items = self.s["collections"].setdefault(name, [])
        for p in paths or []:
            if p not in items:
                items.append(p)
        self.s.save()
        self._fill_collections()
        return name

    def _add_to_collection(self, name, paths):
        items = self.s["collections"].setdefault(name, [])
        for p in paths:
            if p not in items:
                items.append(p)
        self.s.save()
        self._fill_collections()

    def _remove_from_collection(self, name, paths):
        items = self.s["collections"].get(name, [])
        self.s["collections"][name] = [p for p in items if p not in paths]
        self.s.save()
        self._fill_collections()
        self._reload()

    def _rename_collection(self, name):
        new = self._ask(self.tr("coll_name"), name)
        if new and new != name and new not in self.s["collections"]:
            self.s["collections"][new] = self.s["collections"].pop(name)
            self.s.save()
            if self.current == ("coll", name):
                self.current = ("coll", new)
            self._fill_collections()

    def _delete_collection(self, name):
        if QtWidgets.QMessageBox.question(self, self.tr("title"), self.tr("del_coll") + ": " + name + "؟") == QtWidgets.QMessageBox.Yes:
            self.s["collections"].pop(name, None)
            self.s.save()
            self._fill_collections()

    # ---------- listing
    def _kinds(self):
        k = self.kind.currentData()
        return {k} if k else None

    def _reload(self):
        mode, arg = self.current
        text = self.search.text().strip()
        kinds, rec = self._kinds(), self.sub.isChecked()
        self.token += 1
        tok = self.token

        def from_paths(paths):
            words = scan.query_words(text)
            out = []
            for p in paths:
                if not os.path.exists(p):
                    continue
                a = scan.asset_for(p)
                if a and (not kinds or a.kind in kinds) and scan.matches(a, words):
                    out.append(a)
            return out
        if mode in ("favorites", "recent", "coll", "tag", "rated"):
            if mode == "coll":
                paths = list(self.s["collections"].get(arg, []))
            elif mode == "tag":
                paths = index.paths_with_tag(arg)
            elif mode == "rated":
                paths = index.paths_rated(4)
            else:
                paths = list(self.s["favorites" if mode == "favorites" else "recent"])
            fn = lambda: from_paths(paths)
        elif text:
            roots = [arg] if mode == "folder" and arg else list(self.s["roots"])
            fn = lambda: scan.search(roots, text, kinds, cancel=lambda: tok != self.token)
        elif mode == "folder":
            # a folder with no direct items (e.g. a library root): show what its subfolders hold
            fn = lambda: scan.list_folder(arg, rec, kinds) or ([] if rec else scan.list_folder(arg, True, kinds, limit=3000))
        else:
            fn = lambda: []
        self.status.setText("…")
        self.pool.start(ListJob(tok, fn, self.sig))

    def _sorted(self, assets):
        key = self.sort.currentData() or "name"
        if key == "date":
            return sorted(assets, key=lambda a: -(a.mtime or 0))
        if key == "size":
            return sorted(assets, key=lambda a: -(a.size or 0))
        if key == "kind":
            return sorted(assets, key=lambda a: (a.kind, a.name.lower()))
        if key == "rating":
            return sorted(assets, key=lambda a: (-self.model.ratings.get(a.path, 0), a.name.lower()))
        return sorted(assets, key=lambda a: a.name.lower())

    def _on_listed(self, tok, assets):
        if tok != self.token:
            return
        try:
            self.model.ratings = index.ratings([a.path for a in assets])
        except Exception:
            self.model.ratings = {}
        if self.current[0] != "recent" or (self.sort.currentData() or "name") != "name":
            assets = self._sorted(assets)
        self.model.set_assets(assets)
        self._update_status()
        self._on_selection()

    def _update_status(self):
        n = len(self.model.assets)
        txt = ("%d %s" % (n, self.tr("items"))) if n else self.tr("empty")
        sel = self._selected()
        if sel:
            txt += "  ·  " + self.tr("sel_info") % len(sel) + "  (" + human(sum(a.size for a in sel)) + ")"
        self.status.setText(txt)

    def _on_sub(self, v):
        self.s["subfolders"] = bool(v)
        self.s.save()
        self._reload()

    def _on_sort(self, *_):
        self.s["sort"] = self.sort.currentData()
        self.s.save()
        self.model.set_assets(self._sorted(self.model.assets))

    def _on_view(self, on):
        self.s["view"] = "list" if on else "grid"
        self.s.save()
        self._apply_view()

    def _on_details(self, on):
        self.s["details"] = bool(on)
        self.s.save()
        self.details.setVisible(on)
        if on:
            self._on_selection()

    def _apply_view(self):
        s = self.slider.value()
        if self.viewb.isChecked():
            self.model.list_mode = True
            self.view.setViewMode(QtWidgets.QListView.ListMode)
            self.view.setWordWrap(False)
            ic = max(32, min(64, s // 3))
            if self.model.size != ic:
                self.model.set_size(ic)
            self.view.setIconSize(QtCore.QSize(ic, ic))
            self.view.setGridSize(QtCore.QSize())
            self.view.setSpacing(1)
        else:
            self.model.list_mode = False
            if self.model.size != s:
                self.model.set_size(s)
            self.view.setViewMode(QtWidgets.QListView.IconMode)
            self.view.setWordWrap(True)
            self.view.setIconSize(QtCore.QSize(s, s))
            self.view.setGridSize(QtCore.QSize(s + 18, s + 44))
            self.view.setSpacing(4)
        self.model.layoutChanged.emit()

    def _apply_size(self):
        self._apply_view()

    def _on_size(self, v):
        self.s["thumb"] = int(v)
        self._apply_view()
        QtCore.QTimer.singleShot(800, self.s.save)

    def _on_selection(self):
        self._update_status()
        if not self.details.isVisible():
            return
        sel = self._selected()
        pm = None
        if sel:
            pm = self.model.pix.get(sel[0].path)
            # a bigger preview than the grid thumbnail when one is cached on disk
            try:
                img = thumbs.make_thumb(sel[0]) if sel[0].path in self.model.pix else None
                if img is not None and not img.isNull():
                    pm = QtGui.QPixmap.fromImage(img)
            except Exception:
                pass
        self.details.show_assets(sel, pm)

    def _meta_changed(self):
        sel = self._selected()
        try:
            self.model.ratings.update(index.ratings([a.path for a in sel]))
            for a in sel:
                if a.path not in index.ratings([a.path]):
                    self.model.ratings.pop(a.path, None)
        except Exception:
            pass
        self.model.layoutChanged.emit()
        self._fill_tags()

    # ---------- actions
    def _selected(self):
        try:
            rows = sorted({ix.row() for ix in self.view.selectionModel().selectedIndexes()})
        except Exception:
            return []
        return [self.model.assets[r] for r in rows if r < len(self.model.assets)]

    def _run(self, fn, label):
        try:
            if pymxs:
                with pymxs.undo(True, "ITQAN " + label):
                    return fn()
            return fn()
        except Exception as e:
            msg = str(e)
            QtWidgets.QMessageBox.warning(self, self.tr("title"), self.tr(msg) if msg in ("unsaved",) else msg)
            return None

    def _insert(self, assets, how=None):
        for a in assets:
            if not a:
                continue
            fn = {"xref": maxops.xref_scene, "xobj": maxops.xref_objects}.get(how)
            r = self._run((lambda a=a: fn(a.path)) if fn else (lambda a=a: maxops.insert(a)), a.name)
            if r is None:
                continue
            self.s.push_recent(a.path)
            if a.kind in ("material", "map") and isinstance(r, int) and not fn:
                self.status.setText(self.tr("done_apply") % r if r else self.tr("select_first"))
            else:
                self.status.setText(self.tr("done_insert") + a.name)
        try:
            if pymxs:
                pymxs.runtime.redrawViews()
        except Exception:
            pass

    def _item_menu(self, pos):
        ix = self.view.indexAt(pos)
        if not ix.isValid():
            return
        a = ix.data(QtCore.Qt.UserRole)
        sel = self._selected() or [a]
        paths = [x.path for x in sel]
        tr = self.tr
        m = QtWidgets.QMenu(self)
        label = {"scene": "a_merge", "model": "a_insert", "material": "a_apply", "map": "a_apply", "hdri": "a_env", "ies": "a_ies", "matlib": "a_matlib"}.get(a.kind, "a_insert")
        m.addAction(tr(label), lambda: self._insert(sel))
        if a.kind == "scene" or (a.kind == "model" and a.ext == ".max"):
            m.addAction(tr("a_open"), lambda: self._run(lambda: maxops.open_scene(a.path), "open"))
            m.addAction(tr("a_xref"), lambda: self._insert(sel, "xref"))
            m.addAction(tr("a_xobj"), lambda: self._insert(sel, "xobj"))
        if a.kind == "hdri":
            m.addAction(tr("a_apply"), lambda: self._run(lambda: maxops.apply_map(a.path), "map"))
        m.addSeparator()
        m.addAction(tr("a_fav"), lambda: self._fav(sel))
        rm = m.addMenu(tr("a_rate"))
        rm.addAction(tr("no_rating"), lambda: self._rate_selected(0, sel))
        for n in range(1, 6):
            rm.addAction("★" * n, lambda n=n: self._rate_selected(n, sel))
        cm = m.addMenu(tr("add_coll"))
        for name in sorted(self.s["collections"], key=str.lower):
            cm.addAction(name, lambda name=name: self._add_to_collection(name, paths))
        cm.addSeparator()
        cm.addAction(tr("new_coll"), lambda: self._new_collection(paths))
        if self.current[0] == "coll":
            m.addAction(tr("rm_coll"), lambda: self._remove_from_collection(self.current[1], paths))
        m.addAction(tr("a_tags"), lambda: self._edit_tags(sel))
        m.addSeparator()
        if len(sel) == 1:
            m.addAction(tr("a_rename") + "\tF2", lambda: self._rename(a))
        m.addAction(tr("a_explorer"), lambda: _explore(a.path))
        m.addAction(tr("a_copy"), self._copy_paths)
        m.exec(self.view.viewport().mapToGlobal(pos))

    def _copy_paths(self):
        sel = self._selected()
        if sel:
            QtWidgets.QApplication.clipboard().setText("\n".join(x.path for x in sel))

    def _fav(self, assets):
        for a in assets:
            self.s.toggle_favorite(a.path)
        self.model.favs = set(self.s["favorites"])
        self.model.layoutChanged.emit()
        if self.current[0] == "favorites":
            self._reload()

    def _rate_selected(self, n, assets=None):
        assets = assets or self._selected()
        if not assets:
            return
        index.set_rating([a.path for a in assets], n)
        for a in assets:
            if n:
                self.model.ratings[a.path] = n
            else:
                self.model.ratings.pop(a.path, None)
        self.model.layoutChanged.emit()
        self._on_selection()

    def _edit_tags(self, assets):
        if not assets:
            return
        cur = ", ".join(index.tags_of(assets[0].path))
        v, ok = QtWidgets.QInputDialog.getText(self, self.tr("a_tags"), self.tr("tags_ph"), QtWidgets.QLineEdit.Normal, cur)
        if not ok:
            return
        index.set_tags([a.path for a in assets], v.replace("،", ",").split(","))
        self._fill_tags()
        self._on_selection()

    def _rename_selected(self):
        sel = self._selected()
        if len(sel) == 1:
            self._rename(sel[0])

    def _rename(self, a):
        base = os.path.basename(a.path.rstrip("\\/"))
        new = self._ask(self.tr("new_name"), base)
        if not new or new == base:
            return
        if not a.is_dir and not os.path.splitext(new)[1]:
            new += a.ext
        dst = os.path.join(os.path.dirname(a.path.rstrip("\\/")), new)
        if os.path.exists(dst):
            QtWidgets.QMessageBox.warning(self, self.tr("title"), self.tr("exists"))
            return
        try:
            os.rename(a.path, dst)
            # a preview / sidecar image with the same name moves with the file
            if not a.is_dir and a.preview and a.preview != a.path and os.path.splitext(os.path.basename(a.preview))[0].lower() == a.name.lower():
                pdst = os.path.join(os.path.dirname(a.preview), os.path.splitext(new)[0] + os.path.splitext(a.preview)[1])
                if not os.path.exists(pdst):
                    os.rename(a.preview, pdst)
        except Exception as e:
            QtWidgets.QMessageBox.warning(self, self.tr("title"), str(e))
            return
        try:
            index.move_tags(a.path, dst)
        except Exception:
            pass
        self.s.rename_path(a.path, dst)
        self.model.favs = set(self.s["favorites"])
        self._reload()

    # ---------- scene tab: project
    def _fill_projects(self):
        self.proj.clear()
        cur = self.s.get("project_dir") or ""
        items = [p for p in ([cur] if cur else []) + [p for p in self.s.get("projects", []) if p != cur]]
        for p in items:
            self.proj.addItem(p, p)
        if not items:
            self.proj.addItem("—", "")

    def _pick_project(self, i):
        d = self.proj.itemData(i)
        if d and os.path.isdir(d):
            self._apply_project(d, False)

    def _apply_project(self, d, create):
        self._run(lambda: maxops.set_project(d, create), "project")
        self.s["project_dir"] = d
        projs = [p for p in self.s.get("projects", []) if p != d]
        projs.insert(0, d)
        self.s["projects"] = projs[:20]
        self.s.save()
        self._fill_projects()

    def _set_project(self, create):
        d = QtWidgets.QFileDialog.getExistingDirectory(self, self.tr("set_project"), self.s.get("project_dir") or "")
        if d:
            self._apply_project(os.path.normpath(d), create)

    def _need_project(self):
        d = self.s.get("project_dir") or ""
        if not d or not os.path.isdir(d):
            QtWidgets.QMessageBox.information(self, self.tr("title"), self.tr("no_project"))
            return ""
        return d

    def _save_to_project(self):
        d = self._need_project()
        if d:
            r = self._run(lambda: maxops.save_to_project(d), "save")
            if r:
                self.scene_status.setText(self.tr("saved_as") % r)
                self._stats()

    def _inc_save(self):
        r = self._run(maxops.incremental_save, "save")
        if r:
            self.scene_status.setText(self.tr("saved_as") % r)
            self._stats()

    def _render_out(self):
        d = self._need_project()
        if d:
            r = self._run(lambda: maxops.set_render_output(d), "render")
            if r:
                self.scene_status.setText(self.tr("render_set") % r)

    # ---------- scene tab: info
    def _stats(self):
        st = self._run(maxops.scene_stats, "stats")
        if not st:
            return
        loc = QtCore.QLocale(QtCore.QLocale.English)
        for k, lab in self.stat_lbl.items():
            v = st.get(k, "")
            if k == "size":
                lab.setText(human(v) if v else "—")
            elif isinstance(v, int):
                lab.setText(loc.toString(v))
            else:
                lab.setText(str(v) or "—")
        self.stat_file.setText(st.get("file") or "")

    # ---------- scene tab: files
    def _fill_files(self):
        tr = self.tr
        self.files.setSortingEnabled(False)
        self.files.clear()
        mode = self.ffilter.currentData()
        proj = os.path.normcase(os.path.abspath(self.s.get("project_dir") or "")) if self.s.get("project_dir") else ""
        miss, shown = 0, 0
        for r in sorted(self.refs, key=lambda x: (bool(x["found"]), x["path"].lower())):
            if not r["found"]:
                miss += 1
            if mode == "f_missing" and r["found"]:
                continue
            if mode == "f_outside" and (not r["found"] or (proj and os.path.normcase(os.path.abspath(r["found"])).startswith(proj))):
                continue
            size = ""
            if r["found"]:
                try:
                    size = human(os.path.getsize(r["found"]))
                except Exception:
                    pass
            it = QtWidgets.QTreeWidgetItem([r["found"] or r["path"], os.path.splitext(r["path"])[1].lower().lstrip("."), r["label"], size,
                                            tr("ok") if r["found"] else tr("lost")])
            it.setData(0, QtCore.Qt.UserRole, r)
            it.setToolTip(0, r["path"])
            if not r["found"]:
                it.setForeground(4, QtGui.QBrush(QtGui.QColor("#dc2626")))
            self.files.addTopLevelItem(it)
            shown += 1
        self.files.setSortingEnabled(True)
        self.scene_status.setText(tr("scan_result") % (len(self.refs), miss))

    def _sel_refs(self, all_if_none=False):
        sel = [it.data(0, QtCore.Qt.UserRole) for it in self.files.selectedItems()]
        if not sel and all_if_none:
            sel = [self.files.topLevelItem(i).data(0, QtCore.Qt.UserRole) for i in range(self.files.topLevelItemCount())]
        return [r for r in sel if r]

    def _scan(self):
        r = self._run(maxops.scene_files, "scan")
        if r is not None:
            self.refs = r
            self._fill_files()
            self._stats()

    def _select_users(self, refs=None):
        if not self.refs:
            self._scan()
        refs = refs or self._sel_refs(all_if_none=False)
        if not refs:
            self.scene_status.setText(self.tr("sel_rows"))
            return
        n = self._run(lambda: maxops.select_users(refs), "select")
        if n is not None:
            self.scene_status.setText(self.tr("selected_n") % n)
            try:
                pymxs.runtime.redrawViews()
            except Exception:
                pass

    def _relink(self):
        if not self.refs:
            self._scan()
        d = QtWidgets.QFileDialog.getExistingDirectory(self, self.tr("relink"))
        if not d:
            return
        miss = sum(1 for r in self.refs if not r["found"])
        n = self._run(lambda: maxops.relink(self.refs, d), "relink") or 0
        self._fill_files()
        self.scene_status.setText(self.tr("relinked") % (n, miss))

    def _repath(self):
        if not self.refs:
            self._scan()
        refs = self._sel_refs(all_if_none=True)
        d = QtWidgets.QFileDialog.getExistingDirectory(self, self.tr("b_repath"), self.s.get("project_dir") or "")
        if not d:
            return
        n = self._run(lambda: maxops.repath(refs, d), "repath") or 0
        self._fill_files()
        self.scene_status.setText(self.tr("done_n") % n)

    def _path_op(self, op):
        if not self.refs:
            self._scan()
        refs = self._sel_refs(all_if_none=True)
        if op == "rel":
            d = self._need_project()
            if not d:
                return
            n = self._run(lambda: maxops.make_relative(refs, d), "paths")
        elif op == "abs":
            n = self._run(lambda: maxops.make_absolute(refs), "paths")
        else:
            n = self._run(lambda: maxops.strip_paths(refs), "paths")
        self._fill_files()
        self.scene_status.setText(self.tr("done_n") % (n or 0))

    def _open_file_folder(self):
        refs = self._sel_refs()
        if refs and refs[0]["found"]:
            _explore(refs[0]["found"])

    def _collect(self):
        self._scan()
        d = QtWidgets.QFileDialog.getExistingDirectory(self, self.tr("collect"), self.s.get("project_dir") or "")
        if not d:
            return
        try:
            n, scene = maxops.collect(self.refs, d)
        except RuntimeError as e:
            QtWidgets.QMessageBox.information(self, self.tr("title"), self.tr(str(e)) if str(e) == "unsaved" else str(e))
            return
        except Exception as e:
            QtWidgets.QMessageBox.warning(self, self.tr("title"), str(e))
            return
        self._fill_files()
        QtWidgets.QMessageBox.information(self, self.tr("title"), self.tr("collected") % (n, d, scene))

    def _archive(self):
        self._scan()
        if pymxs is None:
            return
        rt = pymxs.runtime
        if not rt.maxFileName:
            QtWidgets.QMessageBox.information(self, self.tr("title"), self.tr("unsaved"))
            return
        stem = os.path.splitext(str(rt.maxFileName))[0]
        start = os.path.join(self.s.get("project_dir") or str(rt.maxFilePath), stem + "_archive.zip")
        out, _ = QtWidgets.QFileDialog.getSaveFileName(self, self.tr("b_archive"), start, "ZIP (*.zip)")
        if not out:
            return
        QtWidgets.QApplication.setOverrideCursor(QtCore.Qt.WaitCursor)
        try:
            n, miss = maxops.archive(self.refs, out)
        except Exception as e:
            QtWidgets.QApplication.restoreOverrideCursor()
            QtWidgets.QMessageBox.warning(self, self.tr("title"), self.tr(str(e)) if str(e) == "unsaved" else str(e))
            return
        QtWidgets.QApplication.restoreOverrideCursor()
        msg = self.tr("archived") % (n, out) + (self.tr("archived_miss") % miss if miss else "")
        QtWidgets.QMessageBox.information(self, self.tr("title"), msg)

    # ---------- misc
    def _toggle_lang(self):
        self.s["lang"] = "en" if self.s.get("lang", "ar") == "ar" else "ar"
        self.s.save()
        rebuild()

    def _logout(self):
        core.logout(self.s)
        close()


def _explore(path):
    try:
        if sys.platform.startswith("win"):
            p = os.path.normpath(path)
            subprocess.Popen(["explorer", "/select,", p] if os.path.isfile(p) else ["explorer", p])
        else:
            QtGui.QDesktopServices.openUrl(QtCore.QUrl.fromLocalFile(os.path.dirname(path)))
    except Exception:
        pass


# ---------------------------------------------------------------- dock / entry points
class PMDock(QtWidgets.QDockWidget):
    def __init__(self, settings, parent=None):
        super().__init__(Tr(settings.get("lang", "ar"))("title"), parent)
        self.setObjectName("ITQAN_ProjectManager")
        self.setAllowedAreas(QtCore.Qt.AllDockWidgetAreas)
        self.setAttribute(QtCore.Qt.WA_DeleteOnClose)
        self.setWidget(PMWidget(settings, self))
        self.setMinimumWidth(360)


def _main_window():
    if GetQMaxMainWindow:
        try:
            return GetQMaxMainWindow()
        except Exception:
            return None
    return None


def close():
    global _instance
    if _instance is not None:
        try:
            _instance.close()
            _instance.deleteLater()
        except Exception:
            pass
    _instance = None


def rebuild():
    close()
    return show()


def show():
    global _instance
    settings = core.Settings()
    tr = Tr(settings.get("lang", "ar"))
    parent = _main_window()
    ok, reason = core.check(settings)
    if not ok:
        dlg = ActivateDialog(settings, tr, reason, parent)
        if dlg.exec() != QtWidgets.QDialog.Accepted:
            return None
    if _instance is not None:
        try:
            _instance.show()
            _instance.raise_()
            return _instance
        except Exception:
            _instance = None
    if parent is not None:
        _instance = PMDock(settings, parent)
        parent.addDockWidget(QtCore.Qt.RightDockWidgetArea, _instance)
        _instance.setFloating(False)
        _instance.show()
    else:  # outside 3ds Max
        _instance = PMDock(settings)
        _instance.setFloating(True)
        _instance.resize(900, 640)
        _instance.show()
    return _instance
