# ITQAN Project Manager — dockable panel for 3ds Max (PySide6).
import os, sys, subprocess
from PySide6 import QtCore, QtGui, QtWidgets

from . import core, scan, thumbs, maxops, __version__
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
            return ("★ " if a.path in self.favs else "") + a.name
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
        self.current = ("", "")  # (mode, path) mode: folder | favorites | recent | search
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
        self.footer = QtWidgets.QLabel((tr("licensed_to") + who + "  ·  " if who else "") + "v" + __version__ + "  ·  3ds Max 2025 – 2027")
        self.footer.setStyleSheet("color:#888;font-size:11px")
        langb = QtWidgets.QToolButton()
        langb.setText(tr("lang"))
        langb.clicked.connect(self._toggle_lang)
        menu = QtWidgets.QToolButton()
        menu.setText("⋯")
        menu.setPopupMode(QtWidgets.QToolButton.InstantPopup)
        m = QtWidgets.QMenu(menu)
        m.addAction(tr("add_lib"), self._add_root)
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
        self.sub = QtWidgets.QCheckBox(tr("subfolders"))
        self.sub.setChecked(bool(self.s.get("subfolders")))
        self.slider = QtWidgets.QSlider(QtCore.Qt.Horizontal)
        self.slider.setRange(64, 256)
        self.slider.setValue(int(self.s.get("thumb", 128)))
        self.slider.setFixedWidth(90)
        self.slider.setToolTip(tr("size"))
        addb = QtWidgets.QToolButton()
        addb.setText("+")
        addb.setToolTip(tr("add_lib"))
        addb.clicked.connect(self._add_root)
        top.addWidget(self.search, 1)
        top.addWidget(self.kind)
        top.addWidget(self.sub)
        top.addWidget(self.slider)
        top.addWidget(addb)
        lay.addLayout(top)

        split = QtWidgets.QSplitter(QtCore.Qt.Horizontal)
        self.tree = QtWidgets.QTreeWidget()
        self.tree.setHeaderHidden(True)
        self.tree.setMinimumWidth(150)
        self.tree.setContextMenuPolicy(QtCore.Qt.CustomContextMenu)
        self.model = AssetModel(self)
        self.model.favs = set(self.s["favorites"])
        self.model.set_size(self.slider.value())
        self.view = QtWidgets.QListView()
        self.view.setModel(self.model)
        self.view.setViewMode(QtWidgets.QListView.IconMode)
        self.view.setResizeMode(QtWidgets.QListView.Adjust)
        self.view.setMovement(QtWidgets.QListView.Static)
        self.view.setUniformItemSizes(True)
        self.view.setWordWrap(True)
        self.view.setSelectionMode(QtWidgets.QAbstractItemView.ExtendedSelection)
        self.view.setDragEnabled(True)
        self.view.setDragDropMode(QtWidgets.QAbstractItemView.DragOnly)
        self.view.setContextMenuPolicy(QtCore.Qt.CustomContextMenu)
        self.view.setSpacing(4)
        self._apply_size()
        split.addWidget(self.tree)
        split.addWidget(self.view)
        split.setStretchFactor(1, 1)
        split.setSizes([180, 520])
        lay.addWidget(split, 1)
        self.status = QtWidgets.QLabel("")
        self.status.setStyleSheet("color:#888")
        lay.addWidget(self.status)

        self._fill_tree()
        self.tree.currentItemChanged.connect(self._on_tree)
        self.tree.itemExpanded.connect(self._expand)
        self.tree.customContextMenuRequested.connect(self._tree_menu)
        self.view.doubleClicked.connect(lambda ix: self._insert([ix.data(QtCore.Qt.UserRole)]))
        self.view.customContextMenuRequested.connect(self._item_menu)
        self.kind.currentIndexChanged.connect(lambda *_: self._reload())
        self.sub.toggled.connect(self._on_sub)
        self.slider.valueChanged.connect(self._on_size)
        self._search_timer = QtCore.QTimer(self)
        self._search_timer.setSingleShot(True)
        self._search_timer.setInterval(400)
        self._search_timer.timeout.connect(self._reload)
        self.search.textChanged.connect(lambda *_: self._search_timer.start())
        # restore last folder
        last = self.s.get("last_root") or (self.s["roots"][0] if self.s["roots"] else "")
        self._select_path(last)
        if not self.s["roots"]:
            self.status.setText(tr("empty"))
        return w

    def _scene_tab(self):
        tr = self.tr
        w = QtWidgets.QWidget()
        lay = QtWidgets.QVBoxLayout(w)
        pr = QtWidgets.QGroupBox(tr("project"))
        pl = QtWidgets.QHBoxLayout(pr)
        self.proj = QtWidgets.QLabel(self.s.get("project_dir") or "—")
        self.proj.setLayoutDirection(QtCore.Qt.LeftToRight)
        b_set = QtWidgets.QPushButton(tr("set_project"))
        b_make = QtWidgets.QPushButton(tr("make_project"))
        b_set.clicked.connect(lambda: self._set_project(False))
        b_make.clicked.connect(lambda: self._set_project(True))
        pl.addWidget(self.proj, 1)
        pl.addWidget(b_set)
        pl.addWidget(b_make)
        lay.addWidget(pr)
        mg = QtWidgets.QGroupBox(tr("missing"))
        ml = QtWidgets.QVBoxLayout(mg)
        row = QtWidgets.QHBoxLayout()
        for key, fn in (("scan", self._scan), ("relink", self._relink), ("collect", self._collect)):
            b = QtWidgets.QPushButton(tr(key))
            b.clicked.connect(fn)
            row.addWidget(b)
        row.addStretch(1)
        ml.addLayout(row)
        self.files = QtWidgets.QTreeWidget()
        self.files.setHeaderLabels([tr("col_file"), tr("col_used"), tr("col_state")])
        self.files.setRootIsDecorated(False)
        self.files.setColumnWidth(0, 300)
        ml.addWidget(self.files, 1)
        self.scene_status = QtWidgets.QLabel("")
        ml.addWidget(self.scene_status)
        lay.addWidget(mg, 1)
        return w

    # ---------- tree
    def _fill_tree(self):
        tr = self.tr
        self.tree.clear()
        self.n_libs = QtWidgets.QTreeWidgetItem([tr("libraries")])
        self.n_fav = QtWidgets.QTreeWidgetItem(["★ " + tr("favorites")])
        self.n_rec = QtWidgets.QTreeWidgetItem(["⟲ " + tr("recent")])
        for n, mode in ((self.n_libs, "libs"), (self.n_fav, "favorites"), (self.n_rec, "recent")):
            n.setData(0, QtCore.Qt.UserRole, (mode, ""))
            self.tree.addTopLevelItem(n)
        for r in self.s["roots"]:
            self._add_folder_item(self.n_libs, r, os.path.basename(r.rstrip("\\/")) or r)
        self.n_libs.setExpanded(True)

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
        if mode == "libs":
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
        m = QtWidgets.QMenu(self)
        m.addAction(self.tr("add_lib"), self._add_root)
        if it and it.parent() is self.n_libs:
            path = it.data(0, QtCore.Qt.UserRole)[1]
            m.addAction(self.tr("remove_lib"), lambda: self._remove_root(path))
        if it and (it.data(0, QtCore.Qt.UserRole) or ("",))[0] == "folder":
            path = it.data(0, QtCore.Qt.UserRole)[1]
            m.addAction(self.tr("a_explorer"), lambda: _explore(path))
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

    # ---------- listing
    def _kinds(self):
        k = self.kind.currentData()
        return {k} if k else None

    def _reload(self):
        mode, path = self.current
        text = self.search.text().strip()
        kinds, rec = self._kinds(), self.sub.isChecked()
        self.token += 1
        tok = self.token
        if text:
            roots = [path] if mode == "folder" and path else list(self.s["roots"])
            fn = lambda: scan.search(roots, text, kinds, cancel=lambda: tok != self.token)
        elif mode == "folder":
            # مجلد بلا عناصر مباشرة (مثل جذر المكتبة): نعرض محتوى مجلداته الفرعية
            fn = lambda: scan.list_folder(path, rec, kinds) or ([] if rec else scan.list_folder(path, True, kinds, limit=3000))
        elif mode in ("favorites", "recent"):
            paths = list(self.s["favorites" if mode == "favorites" else "recent"])
            fn = lambda: [a for a in (scan.asset_for(p) for p in paths if os.path.exists(p)) if a and (not kinds or a.kind in kinds)]
        else:
            fn = lambda: []
        self.status.setText("…")
        self.pool.start(ListJob(tok, fn, self.sig))

    def _on_listed(self, tok, assets):
        if tok != self.token:
            return
        self.model.set_assets(assets)
        self.status.setText(("%d %s" % (len(assets), self.tr("items"))) if assets else self.tr("empty"))

    def _on_sub(self, v):
        self.s["subfolders"] = bool(v)
        self.s.save()
        self._reload()

    def _apply_size(self):
        s = self.slider.value()
        self.view.setIconSize(QtCore.QSize(s, s))
        self.view.setGridSize(QtCore.QSize(s + 18, s + 40))

    def _on_size(self, v):
        self.s["thumb"] = int(v)
        self.model.set_size(int(v))
        self._apply_size()
        QtCore.QTimer.singleShot(800, self.s.save)

    # ---------- actions
    def _selected(self):
        return [ix.data(QtCore.Qt.UserRole) for ix in self.view.selectionModel().selectedIndexes()]

    def _run(self, fn, label):
        try:
            if pymxs:
                with pymxs.undo(True, "ITQAN " + label):
                    return fn()
            return fn()
        except Exception as e:
            QtWidgets.QMessageBox.warning(self, self.tr("title"), str(e))
            return None

    def _insert(self, assets):
        done = []
        for a in assets:
            if not a:
                continue
            r = self._run(lambda a=a: maxops.insert(a), a.name)
            if r is None:
                continue
            self.s.push_recent(a.path)
            done.append(a)
            if a.kind in ("material", "map") and isinstance(r, int):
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
        tr = self.tr
        m = QtWidgets.QMenu(self)
        label = {"scene": "a_merge", "model": "a_insert", "material": "a_apply", "map": "a_apply", "hdri": "a_env", "ies": "a_ies", "matlib": "a_matlib"}.get(a.kind, "a_insert")
        m.addAction(tr(label), lambda: self._insert(sel))
        if a.kind == "scene":
            m.addAction(tr("a_open"), lambda: self._run(lambda: maxops.open_scene(a.path), "open"))
        if a.kind == "hdri":
            m.addAction(tr("a_apply"), lambda: self._run(lambda: maxops.apply_map(a.path), "map"))
        m.addSeparator()
        m.addAction(tr("a_fav"), lambda: self._fav(sel))
        m.addAction(tr("a_explorer"), lambda: _explore(a.path))
        m.addAction(tr("a_copy"), lambda: QtWidgets.QApplication.clipboard().setText("\n".join(x.path for x in sel)))
        m.exec(self.view.viewport().mapToGlobal(pos))

    def _fav(self, assets):
        for a in assets:
            self.s.toggle_favorite(a.path)
        self.model.favs = set(self.s["favorites"])
        self.model.layoutChanged.emit()
        if self.current[0] == "favorites":
            self._reload()

    # ---------- scene tab
    def _fill_files(self):
        tr = self.tr
        self.files.clear()
        miss = 0
        for r in sorted(self.refs, key=lambda x: (bool(x["found"]), x["path"].lower())):
            it = QtWidgets.QTreeWidgetItem([r["found"] or r["path"], r["label"], tr("ok") if r["found"] else tr("lost")])
            if not r["found"]:
                miss += 1
                it.setForeground(2, QtGui.QBrush(QtGui.QColor("#dc2626")))
            self.files.addTopLevelItem(it)
        self.scene_status.setText(tr("scan_result") % (len(self.refs), miss))

    def _scan(self):
        r = self._run(maxops.scene_files, "scan")
        if r is not None:
            self.refs = r
            self._fill_files()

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

    def _set_project(self, create):
        d = QtWidgets.QFileDialog.getExistingDirectory(self, self.tr("set_project"), self.s.get("project_dir") or "")
        if not d:
            return
        self._run(lambda: maxops.set_project(d, create), "project")
        self.s["project_dir"] = d
        self.s.save()
        self.proj.setText(d)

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
