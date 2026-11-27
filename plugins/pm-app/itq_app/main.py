# ITQAN Project Manager — standalone Windows app.
import os, sys, subprocess, threading

from PySide6 import QtCore, QtGui, QtWidgets

from itq_pm import core, scan, thumbs, bridge
from itq_pm.ui import AssetModel, ActivateDialog, _square, _explore
from . import index, maxfile, __version__
from .i18n_app import Tr

KINDS = [("", "all"), ("model", "t_model"), ("material", "t_material"), ("map", "t_map"), ("hdri", "t_hdri"), ("ies", "t_ies"), ("scene", "t_scene"), ("matlib", "t_matlib")]


class Bus(QtCore.QObject):
    progress = QtCore.Signal(str, int)
    indexed = QtCore.Signal(int)
    dupes = QtCore.Signal(list)
    archived = QtCore.Signal(str, int, list)
    thumbs_done = QtCore.Signal(int)


def human(n):
    for u in ("B", "KB", "MB", "GB"):
        if n < 1024:
            return "%.0f %s" % (n, u) if u == "B" else "%.1f %s" % (n, u)
        n /= 1024.0
    return "%.1f TB" % n


# ---------------------------------------------------------------- dialogs
class DupesDialog(QtWidgets.QDialog):
    def __init__(self, tr, groups, parent=None):
        super().__init__(parent)
        self.setWindowTitle(tr("dupes"))
        self.resize(820, 520)
        lay = QtWidgets.QVBoxLayout(self)
        wasted = sum((len(g) - 1) * os.path.getsize(g[0]) for g in groups if os.path.exists(g[0]))
        lay.addWidget(QtWidgets.QLabel(tr("dupes_info") % (len(groups), human(wasted))))
        tree = QtWidgets.QTreeWidget()
        tree.setHeaderLabels([tr("col_file"), tr("size")])
        tree.setColumnWidth(0, 640)
        for g in groups:
            top = QtWidgets.QTreeWidgetItem([os.path.basename(g[0]) + "  ×%d" % len(g), human(os.path.getsize(g[0])) if os.path.exists(g[0]) else ""])
            for p in g:
                it = QtWidgets.QTreeWidgetItem([p, ""])
                it.setData(0, QtCore.Qt.UserRole, p)
                top.addChild(it)
            tree.addTopLevelItem(top)
            top.setExpanded(True)
        tree.itemDoubleClicked.connect(lambda it, _c: it.data(0, QtCore.Qt.UserRole) and _explore(it.data(0, QtCore.Qt.UserRole)))
        lay.addWidget(tree, 1)
        lay.addWidget(QtWidgets.QLabel(tr("dupes_hint")))


class RenameDialog(QtWidgets.QDialog):
    def __init__(self, tr, assets, parent=None):
        super().__init__(parent)
        self.tr, self.assets = tr, assets
        self.setWindowTitle(tr("rename"))
        self.resize(640, 460)
        lay = QtWidgets.QVBoxLayout(self)
        form = QtWidgets.QFormLayout()
        self.pattern = QtWidgets.QLineEdit("{name}")
        self.pattern.setLayoutDirection(QtCore.Qt.LeftToRight)
        self.start = QtWidgets.QSpinBox()
        self.start.setRange(0, 99999)
        self.start.setValue(1)
        self.find = QtWidgets.QLineEdit()
        self.repl = QtWidgets.QLineEdit()
        form.addRow(tr("pattern"), self.pattern)
        form.addRow(tr("start_no"), self.start)
        form.addRow(tr("find"), self.find)
        form.addRow(tr("replace"), self.repl)
        lay.addLayout(form)
        lay.addWidget(QtWidgets.QLabel(tr("pattern_help")))
        self.preview = QtWidgets.QListWidget()
        self.preview.setLayoutDirection(QtCore.Qt.LeftToRight)
        lay.addWidget(self.preview, 1)
        bb = QtWidgets.QDialogButtonBox(QtWidgets.QDialogButtonBox.Ok | QtWidgets.QDialogButtonBox.Cancel)
        bb.accepted.connect(self.accept)
        bb.rejected.connect(self.reject)
        lay.addWidget(bb)
        for w in (self.pattern, self.find, self.repl):
            w.textChanged.connect(self._update)
        self.start.valueChanged.connect(self._update)
        self._update()

    def new_names(self):
        out = []
        for i, a in enumerate(self.assets):
            n = a.name
            if self.find.text():
                n = n.replace(self.find.text(), self.repl.text())
            num = self.start.value() + i
            try:
                n = self.pattern.text().replace("{name}", n).replace("{n}", "%03d" % num).replace("{nn}", "%d" % num)
            except Exception:
                pass
            n = "".join(ch for ch in n if ch not in '\\/:*?"<>|').strip() or a.name
            out.append(n)
        return out

    def _update(self):
        self.preview.clear()
        for a, n in zip(self.assets, self.new_names()):
            self.preview.addItem("%s%s  →  %s%s" % (a.name, a.ext, n, a.ext))


# ---------------------------------------------------------------- main window
class MainWindow(QtWidgets.QMainWindow):
    def __init__(self, settings):
        super().__init__()
        self.s = settings
        self.tr = Tr(settings.get("lang", "ar"))
        self.bus = Bus()
        self.bus.progress.connect(self._on_progress)
        self.bus.indexed.connect(self._on_indexed)
        self.bus.dupes.connect(self._on_dupes)
        self.bus.archived.connect(self._on_archived)
        self.bus.thumbs_done.connect(lambda n: self.statusBar().showMessage(self.tr("thumbs_done") % n, 6000))
        self.mode, self.arg = "folder", ""
        self.indexer = None
        self.setWindowTitle(self.tr("app_title"))
        self.resize(1360, 860)
        self.setLayoutDirection(QtCore.Qt.RightToLeft if self.tr.rtl else QtCore.Qt.LeftToRight)
        self._build()
        self._max_timer = QtCore.QTimer(self)
        self._max_timer.timeout.connect(self._max_status)
        self._max_timer.start(2000)
        self._max_status()
        QtCore.QTimer.singleShot(200, self.reindex)

    # ---------- layout
    def _build(self):
        tr = self.tr
        tb = QtWidgets.QToolBar()
        tb.setMovable(False)
        tb.setIconSize(QtCore.QSize(18, 18))
        self.addToolBar(tb)
        self.search = QtWidgets.QLineEdit()
        self.search.setPlaceholderText(tr("search"))
        self.search.setClearButtonEnabled(True)
        self.search.setMinimumWidth(320)
        self.kind = QtWidgets.QComboBox()
        for k, l in KINDS:
            self.kind.addItem(tr(l), k)
        self.sub = QtWidgets.QCheckBox(tr("subfolders"))
        self.sub.setChecked(True)
        self.slider = QtWidgets.QSlider(QtCore.Qt.Horizontal)
        self.slider.setRange(64, 256)
        self.slider.setValue(int(self.s.get("thumb", 128)))
        self.slider.setFixedWidth(120)
        self.max_lbl = QtWidgets.QLabel()
        tb.addWidget(self.search)
        tb.addWidget(self.kind)
        tb.addWidget(self.sub)
        tb.addSeparator()
        tb.addWidget(self.slider)
        spacer = QtWidgets.QWidget()
        spacer.setSizePolicy(QtWidgets.QSizePolicy.Expanding, QtWidgets.QSizePolicy.Preferred)
        tb.addWidget(spacer)
        tb.addWidget(self.max_lbl)
        lang = QtWidgets.QToolButton()
        lang.setText(tr("lang"))
        lang.clicked.connect(self._toggle_lang)
        tb.addWidget(lang)

        m = self.menuBar()
        fm = m.addMenu(tr("m_library"))
        fm.addAction(tr("add_lib"), self._add_root)
        fm.addAction(tr("add_project"), self._add_project)
        fm.addSeparator()
        fm.addAction(tr("reindex"), self.reindex)
        fm.addSeparator()
        fm.addAction(tr("quit"), self.close)
        tm = m.addMenu(tr("m_tools"))
        tm.addAction(tr("gen_thumbs"), self._gen_thumbs)
        tm.addAction(tr("dupes"), self._find_dupes)
        tm.addAction(tr("rename"), self._rename)
        hm = m.addMenu(tr("m_account"))
        lic = self.s.get("licence") or {}
        hm.addAction((tr("licensed_to") + (lic.get("name") or core.LIC_NAME or lic.get("code", ""))) or "—").setEnabled(False)
        hm.addAction(tr("logout"), self._logout)
        hm.addAction("ITQAN Tools v" + __version__ + "  ·  Windows 10/11 (64-bit) · 3ds Max 2025 – 2027", lambda: QtGui.QDesktopServices.openUrl(QtCore.QUrl(core.SITE)))

        split = QtWidgets.QSplitter(QtCore.Qt.Horizontal)
        self.tree = QtWidgets.QTreeWidget()
        self.tree.setHeaderHidden(True)
        self.tree.setMinimumWidth(220)
        self.tree.setContextMenuPolicy(QtCore.Qt.CustomContextMenu)
        self.stack = QtWidgets.QStackedWidget()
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
        self.stack.addWidget(self.view)
        self.stack.addWidget(self._project_page())
        split.addWidget(self.tree)
        split.addWidget(self.stack)
        split.addWidget(self._details())
        split.setStretchFactor(1, 1)
        split.setSizes([240, 820, 300])
        self.setCentralWidget(split)
        self.statusBar().showMessage("")
        self._fill_tree()

        self.tree.currentItemChanged.connect(self._on_tree)
        self.tree.itemExpanded.connect(self._expand)
        self.tree.customContextMenuRequested.connect(self._tree_menu)
        self.view.doubleClicked.connect(lambda ix: self._primary(ix.data(QtCore.Qt.UserRole)))
        self.view.customContextMenuRequested.connect(self._item_menu)
        self.view.selectionModel().selectionChanged.connect(lambda *_: self._show_details())
        self.kind.currentIndexChanged.connect(lambda *_: self.refresh())
        self.sub.toggled.connect(lambda *_: self.refresh())
        self.slider.valueChanged.connect(self._on_size)
        self._st = QtCore.QTimer(self)
        self._st.setSingleShot(True)
        self._st.setInterval(250)
        self._st.timeout.connect(self.refresh)
        self.search.textChanged.connect(lambda *_: self._st.start())

    def _details(self):
        tr = self.tr
        w = QtWidgets.QWidget()
        w.setMinimumWidth(260)
        lay = QtWidgets.QVBoxLayout(w)
        self.d_img = QtWidgets.QLabel()
        self.d_img.setAlignment(QtCore.Qt.AlignCenter)
        self.d_img.setMinimumHeight(240)
        self.d_img.setStyleSheet("background:#1f2937;border-radius:8px")
        self.d_name = QtWidgets.QLabel()
        self.d_name.setWordWrap(True)
        f = self.d_name.font()
        f.setBold(True)
        f.setPointSize(f.pointSize() + 2)
        self.d_name.setFont(f)
        self.d_meta = QtWidgets.QLabel()
        self.d_meta.setWordWrap(True)
        self.d_meta.setStyleSheet("color:#888")
        self.d_path = QtWidgets.QLabel()
        self.d_path.setWordWrap(True)
        self.d_path.setTextInteractionFlags(QtCore.Qt.TextSelectableByMouse)
        self.d_path.setLayoutDirection(QtCore.Qt.LeftToRight)
        self.d_path.setStyleSheet("color:#888;font-size:11px")
        self.d_tags = QtWidgets.QLineEdit()
        self.d_tags.setPlaceholderText(tr("tags_ph"))
        tsave = QtWidgets.QPushButton(tr("save_tags"))
        tsave.clicked.connect(self._save_tags)
        self.d_tags.returnPressed.connect(self._save_tags)
        self.b_max = QtWidgets.QPushButton(tr("to_max"))
        self.b_max.clicked.connect(lambda: [self._to_max(a) for a in self._selected()])
        b_open = QtWidgets.QPushButton(tr("open"))
        b_open.clicked.connect(lambda: [self._open(a) for a in self._selected()[:5]])
        b_exp = QtWidgets.QPushButton(tr("a_explorer"))
        b_exp.clicked.connect(lambda: self._selected() and _explore(self._selected()[0].path))
        b_fav = QtWidgets.QPushButton(tr("a_fav"))
        b_fav.clicked.connect(lambda: self._fav(self._selected()))
        for x in (self.d_img, self.d_name, self.d_meta, self.d_path):
            lay.addWidget(x)
        lay.addWidget(QtWidgets.QLabel(tr("tags")))
        tl = QtWidgets.QHBoxLayout()
        tl.addWidget(self.d_tags, 1)
        tl.addWidget(tsave)
        lay.addLayout(tl)
        for b in (self.b_max, b_open, b_exp, b_fav):
            lay.addWidget(b)
        lay.addStretch(1)
        return w

    def _project_page(self):
        tr = self.tr
        w = QtWidgets.QWidget()
        lay = QtWidgets.QVBoxLayout(w)
        self.p_title = QtWidgets.QLabel()
        f = self.p_title.font()
        f.setBold(True)
        f.setPointSize(f.pointSize() + 3)
        self.p_title.setFont(f)
        lay.addWidget(self.p_title)
        self.p_scenes = QtWidgets.QListWidget()
        self.p_scenes.setViewMode(QtWidgets.QListView.IconMode)
        self.p_scenes.setIconSize(QtCore.QSize(150, 110))
        self.p_scenes.setGridSize(QtCore.QSize(180, 150))
        self.p_scenes.setResizeMode(QtWidgets.QListView.Adjust)
        self.p_scenes.setMovement(QtWidgets.QListView.Static)
        self.p_scenes.setMaximumHeight(330)
        lay.addWidget(QtWidgets.QLabel(tr("p_scenes")))
        lay.addWidget(self.p_scenes)
        row = QtWidgets.QHBoxLayout()
        for key, fn in (("p_check", self._check_scene), ("p_open_max", self._open_scene_in_max), ("p_archive", self._archive_scene), ("a_explorer", lambda: self._cur_scene() and _explore(self._cur_scene()))):
            b = QtWidgets.QPushButton(tr(key))
            b.clicked.connect(fn)
            row.addWidget(b)
        row.addStretch(1)
        lay.addLayout(row)
        self.p_files = QtWidgets.QTreeWidget()
        self.p_files.setHeaderLabels([tr("col_file"), tr("col_state")])
        self.p_files.setRootIsDecorated(False)
        self.p_files.setColumnWidth(0, 620)
        self.p_files.setLayoutDirection(QtCore.Qt.LeftToRight)
        lay.addWidget(self.p_files, 1)
        self.p_status = QtWidgets.QLabel()
        lay.addWidget(self.p_status)
        self.p_scenes.currentItemChanged.connect(lambda *_: self.p_files.clear())
        self.p_scenes.itemDoubleClicked.connect(lambda *_: self._check_scene())
        return w

    # ---------- tree
    def _fill_tree(self):
        tr = self.tr
        self.tree.clear()
        self.n_libs = QtWidgets.QTreeWidgetItem([tr("libraries")])
        self.n_tags = QtWidgets.QTreeWidgetItem(["# " + tr("tags")])
        self.n_fav = QtWidgets.QTreeWidgetItem(["★ " + tr("favorites")])
        self.n_rec = QtWidgets.QTreeWidgetItem(["⟲ " + tr("recent")])
        self.n_proj = QtWidgets.QTreeWidgetItem(["▣ " + tr("projects")])
        for n, mode in ((self.n_libs, "libs"), (self.n_tags, "tagsroot"), (self.n_fav, "favorites"), (self.n_rec, "recent"), (self.n_proj, "projroot")):
            n.setData(0, QtCore.Qt.UserRole, (mode, ""))
            self.tree.addTopLevelItem(n)
        for r in self.s["roots"]:
            self._folder_item(self.n_libs, r, os.path.basename(r.rstrip("\\/")) or r)
        for p in self.s.get("projects", []):
            it = QtWidgets.QTreeWidgetItem([os.path.basename(p.rstrip("\\/")) or p])
            it.setData(0, QtCore.Qt.UserRole, ("project", p))
            it.setToolTip(0, p)
            self.n_proj.addChild(it)
        self._fill_tags()
        for n in (self.n_libs, self.n_tags, self.n_proj):
            n.setExpanded(True)

    def _fill_tags(self):
        self.n_tags.takeChildren()
        for t, c in index.all_tags():
            it = QtWidgets.QTreeWidgetItem(["%s  (%d)" % (t, c)])
            it.setData(0, QtCore.Qt.UserRole, ("tag", t))
            self.n_tags.addChild(it)

    def _folder_item(self, parent, path, label=None):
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
            self._folder_item(it, p)
        if not subs:
            it.setChildIndicatorPolicy(QtWidgets.QTreeWidgetItem.DontShowIndicator)

    def _on_tree(self, it, _p=None):
        if not it:
            return
        mode, arg = it.data(0, QtCore.Qt.UserRole) or ("", "")
        if mode in ("libs", "tagsroot", "projroot"):
            return
        self.mode, self.arg = mode, arg
        if mode == "project":
            self.stack.setCurrentIndex(1)
            self._load_project(arg)
        else:
            self.stack.setCurrentIndex(0)
            self.refresh()

    def _tree_menu(self, pos):
        it = self.tree.itemAt(pos)
        tr = self.tr
        m = QtWidgets.QMenu(self)
        m.addAction(tr("add_lib"), self._add_root)
        m.addAction(tr("add_project"), self._add_project)
        if it is not None:
            mode, arg = it.data(0, QtCore.Qt.UserRole) or ("", "")
            if it.parent() is self.n_libs:
                m.addAction(tr("remove_lib"), lambda: self._remove("roots", arg))
            if mode == "project":
                m.addAction(tr("remove_project"), lambda: self._remove("projects", arg))
            if mode in ("folder", "project"):
                m.addAction(tr("a_explorer"), lambda: _explore(arg))
        m.exec(self.tree.viewport().mapToGlobal(pos))

    def _add_root(self):
        d = QtWidgets.QFileDialog.getExistingDirectory(self, self.tr("add_lib"))
        if d:
            d = os.path.normpath(d)
            if d not in self.s["roots"]:
                self.s["roots"].append(d)
                self.s.save()
                self._fill_tree()
                self.reindex([d])

    def _add_project(self):
        d = QtWidgets.QFileDialog.getExistingDirectory(self, self.tr("add_project"))
        if d:
            d = os.path.normpath(d)
            self.s.setdefault("projects", [])
            if d not in self.s["projects"]:
                self.s["projects"].append(d)
                self.s.save()
                self._fill_tree()

    def _remove(self, key, path):
        if path in self.s.get(key, []):
            self.s[key].remove(path)
            self.s.save()
            if key == "roots":
                index.forget_root(path)
            self._fill_tree()
            self.refresh()

    # ---------- listing
    def refresh(self):
        if self.stack.currentIndex() != 0:
            return
        text = self.search.text().strip()
        k = self.kind.currentData()
        kinds = {k} if k else None
        mode, arg = self.mode, self.arg
        if mode == "folder" and arg:
            res = index.search(text, kinds, folder=arg)
            if not res and not index.count():
                res = scan.list_folder(arg, True, kinds)
            if not self.sub.isChecked() and not text:
                res = [a for a in res if os.path.normcase(os.path.dirname(a.path)) == os.path.normcase(arg)] or res
        elif mode == "tag":
            res = index.search(text, kinds, tag=arg)
        elif mode in ("favorites", "recent"):
            words = scan.query_words(text)
            res = [a for a in (scan.asset_for(p) for p in self.s[mode] if os.path.exists(p)) if a and (not kinds or a.kind in kinds) and scan.matches(a, words)]
        else:
            res = index.search(text, kinds)
        self.model.set_assets(res)
        self.statusBar().showMessage("%d %s" % (len(res), self.tr("items")))
        self._show_details()

    def _apply_size(self):
        s = self.slider.value()
        self.view.setIconSize(QtCore.QSize(s, s))
        self.view.setGridSize(QtCore.QSize(s + 18, s + 40))

    def _on_size(self, v):
        self.s["thumb"] = int(v)
        self.model.set_size(int(v))
        self._apply_size()
        QtCore.QTimer.singleShot(800, self.s.save)

    def _selected(self):
        return [ix.data(QtCore.Qt.UserRole) for ix in self.view.selectionModel().selectedIndexes()] if self.view.selectionModel() else []

    def _show_details(self):
        sel = self._selected()
        a = sel[0] if sel else None
        if not a:
            self.d_img.clear()
            self.d_name.setText(self.tr("no_sel"))
            self.d_meta.setText("")
            self.d_path.setText("")
            self.d_tags.setText("")
            return
        self.d_name.setText(a.name if len(sel) == 1 else "%s (+%d)" % (a.name, len(sel) - 1))
        self.d_meta.setText("%s · %s" % (self.tr(dict(KINDS).get(a.kind, a.kind)), human(a.size) if a.size else "—"))
        self.d_path.setText(a.path)
        self.d_tags.setText(", ".join(index.tags_of(a.path)))
        img = thumbs.make_thumb(a) or thumbs.type_icon(a.kind, a.ext)
        self.d_img.setPixmap(_square(img, 240))

    def _save_tags(self):
        sel = self._selected()
        if not sel:
            return
        tags = [t for t in self.d_tags.text().replace("،", ",").split(",")]
        index.set_tags([a.path for a in sel], tags)
        self._fill_tags()
        self.statusBar().showMessage(self.tr("tags_saved"), 3000)

    # ---------- actions
    def _primary(self, a):
        if a is None:
            return
        if bridge.max_running():
            self._to_max(a)
        else:
            self._open(a)

    def _to_max(self, a):
        if not bridge.max_running():
            QtWidgets.QMessageBox.information(self, self.tr("app_title"), self.tr("max_off"))
            return
        bridge.send("insert", a.path)
        self.s.push_recent(a.path)
        self.statusBar().showMessage(self.tr("sent") + a.name, 4000)

    def _open(self, a):
        try:
            if sys.platform.startswith("win"):
                os.startfile(a.path)
            else:
                QtGui.QDesktopServices.openUrl(QtCore.QUrl.fromLocalFile(a.path))
            self.s.push_recent(a.path)
        except Exception as e:
            QtWidgets.QMessageBox.warning(self, self.tr("app_title"), str(e))

    def _fav(self, assets):
        for a in assets:
            self.s.toggle_favorite(a.path)
        self.model.favs = set(self.s["favorites"])
        self.model.layoutChanged.emit()

    def _item_menu(self, pos):
        ix = self.view.indexAt(pos)
        if not ix.isValid():
            return
        sel = self._selected() or [ix.data(QtCore.Qt.UserRole)]
        tr = self.tr
        m = QtWidgets.QMenu(self)
        a1 = m.addAction(tr("to_max"), lambda: [self._to_max(a) for a in sel])
        a1.setEnabled(bridge.max_running())
        m.addAction(tr("open"), lambda: [self._open(a) for a in sel[:5]])
        m.addSeparator()
        m.addAction(tr("a_fav"), lambda: self._fav(sel))
        m.addAction(tr("rename"), self._rename)
        m.addAction(tr("a_explorer"), lambda: _explore(sel[0].path))
        m.addAction(tr("a_copy"), lambda: QtWidgets.QApplication.clipboard().setText("\n".join(a.path for a in sel)))
        m.exec(self.view.viewport().mapToGlobal(pos))

    def _max_status(self):
        on = bridge.max_running()
        self.max_lbl.setText(("● " + self.tr("max_on")) if on else ("○ " + self.tr("max_off_short")))
        self.max_lbl.setStyleSheet("color:%s;padding:0 8px" % ("#16a34a" if on else "#94a3b8"))
        self.b_max.setEnabled(on)

    # ---------- index / tools
    def reindex(self, roots=None):
        roots = roots or list(self.s["roots"])
        if not roots:
            self.statusBar().showMessage(self.tr("empty"))
            return
        if self.indexer and self.indexer.is_alive():
            self.indexer.stop = True
        self.indexer = index.Indexer(roots, progress=lambda r, n: self.bus.progress.emit(r, n), done=lambda t: self.bus.indexed.emit(t))
        self.indexer.start()

    def _on_progress(self, root, n):
        self.statusBar().showMessage(self.tr("indexing") % (os.path.basename(root), n))

    def _on_indexed(self, total):
        self.statusBar().showMessage(self.tr("indexed") % index.count(), 6000)
        self.refresh()

    def _gen_thumbs(self):
        assets = index.search("", limit=1000000)
        self.statusBar().showMessage(self.tr("thumbs_run") % len(assets))

        def work():
            n = 0
            for a in assets:
                try:
                    if thumbs.make_thumb(a) is not None:
                        n += 1
                except Exception:
                    pass
            self.bus.thumbs_done.emit(n)
        threading.Thread(target=work, daemon=True).start()

    def _find_dupes(self):
        self.statusBar().showMessage(self.tr("dupes_run"))
        threading.Thread(target=lambda: self.bus.dupes.emit(index.duplicates()), daemon=True).start()

    def _on_dupes(self, groups):
        self.statusBar().showMessage("")
        if not groups:
            QtWidgets.QMessageBox.information(self, self.tr("dupes"), self.tr("no_dupes"))
            return
        DupesDialog(self.tr, groups, self).exec()

    def _rename(self):
        sel = self._selected()
        if not sel:
            return
        dlg = RenameDialog(self.tr, sel, self)
        if dlg.exec() != QtWidgets.QDialog.Accepted:
            return
        done, errs = 0, []
        for a, n in zip(sel, dlg.new_names()):
            if n == a.name:
                continue
            src = a.path
            dst = os.path.join(os.path.dirname(src), n + (a.ext if not a.is_dir else ""))
            if os.path.exists(dst):
                errs.append(os.path.basename(dst))
                continue
            try:
                side = scan.sidecar(src) if not a.is_dir else ""
                os.rename(src, dst)
                if side and side != src:
                    os.rename(side, os.path.join(os.path.dirname(side), n + os.path.splitext(side)[1]))
                index.move_tags(src, dst)
                done += 1
            except Exception as e:
                errs.append("%s: %s" % (a.name, e))
        self.statusBar().showMessage(self.tr("renamed") % done, 5000)
        if errs:
            QtWidgets.QMessageBox.warning(self, self.tr("rename"), "\n".join(errs[:20]))
        self.reindex([r for r in self.s["roots"] if any(x.path.lower().startswith(r.lower()) for x in sel)] or None)

    # ---------- projects
    def _load_project(self, folder):
        self.p_title.setText(folder)
        self.p_scenes.clear()
        self.p_files.clear()
        scenes = []
        for root, dirs, files in os.walk(folder):
            dirs[:] = [d for d in dirs if d.lower() not in ("autoback", "maps", "renderoutput", "sceneassets", "backup")]
            for f in files:
                if f.lower().endswith(".max"):
                    scenes.append(os.path.join(root, f))
            if len(scenes) > 300:
                break
        scenes.sort(key=lambda p: -os.path.getmtime(p))
        for p in scenes:
            a = scan.asset_for(p)
            it = QtWidgets.QListWidgetItem(QtGui.QIcon(_square(thumbs.make_thumb(a) or thumbs.type_icon(a.kind, a.ext), 150)), os.path.basename(p))
            it.setData(QtCore.Qt.UserRole, p)
            it.setToolTip(p)
            self.p_scenes.addItem(it)
        self.p_status.setText(self.tr("p_count") % len(scenes))
        if scenes:
            self.p_scenes.setCurrentRow(0)

    def _cur_scene(self):
        it = self.p_scenes.currentItem()
        return it.data(QtCore.Qt.UserRole) if it else ""

    def _check_scene(self):
        p = self._cur_scene()
        if not p:
            return
        tr = self.tr
        refs = maxfile.assets_of(p)
        self.p_files.clear()
        miss = 0
        for r in refs:
            hit = maxfile.resolve(r, p, finder=index.find_file)
            it = QtWidgets.QTreeWidgetItem([hit or r, tr("ok") if hit else tr("lost")])
            if not hit:
                miss += 1
                it.setForeground(1, QtGui.QBrush(QtGui.QColor("#dc2626")))
            self.p_files.addTopLevelItem(it)
        self.p_status.setText(tr("scan_result") % (len(refs), miss) if refs else tr("p_noassets"))

    def _open_scene_in_max(self):
        p = self._cur_scene()
        if not p:
            return
        if bridge.max_running():
            bridge.send("open", p)
        else:
            self._open(scan.asset_for(p))

    def _archive_scene(self):
        p = self._cur_scene()
        if not p:
            return
        out, _ = QtWidgets.QFileDialog.getSaveFileName(self, self.tr("p_archive"), os.path.splitext(p)[0] + "_archive.zip", "ZIP (*.zip)")
        if not out:
            return
        self.p_status.setText(self.tr("archiving"))
        threading.Thread(target=lambda: self.bus.archived.emit(out, *maxfile.archive(p, out, finder=index.find_file)), daemon=True).start()

    def _on_archived(self, out, found, missing):
        msg = self.tr("archived") % (found, out)
        if missing:
            msg += "\n\n" + self.tr("archive_missing") % len(missing) + "\n" + "\n".join(missing[:15])
        self.p_status.setText(self.tr("archived") % (found, out))
        QtWidgets.QMessageBox.information(self, self.tr("p_archive"), msg)

    # ---------- misc
    def _toggle_lang(self):
        self.s["lang"] = "en" if self.s.get("lang", "ar") == "ar" else "ar"
        self.s.save()
        QtWidgets.QMessageBox.information(self, "ITQAN", self.tr("restart"))

    def _logout(self):
        core.logout(self.s)
        self.close()

    def closeEvent(self, e):
        if self.indexer and self.indexer.is_alive():
            self.indexer.stop = True
        super().closeEvent(e)


def run():
    app = QtWidgets.QApplication.instance() or QtWidgets.QApplication(sys.argv)
    app.setApplicationName("ITQAN Project Manager")
    app.setStyle("Fusion")
    ico = os.path.join(os.path.dirname(os.path.abspath(__file__)), "icon.png")
    if os.path.isfile(ico):
        app.setWindowIcon(QtGui.QIcon(ico))
    settings = core.Settings()
    settings.setdefault("projects", [])
    tr = Tr(settings.get("lang", "ar"))
    ok, reason = core.check(settings)
    if not ok:
        dlg = ActivateDialog(settings, tr, reason)
        if dlg.exec() != QtWidgets.QDialog.Accepted:
            return 0
    w = MainWindow(settings)
    w.show()
    return app.exec()
