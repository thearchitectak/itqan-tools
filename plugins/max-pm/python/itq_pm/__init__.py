# ITQAN Tools | Project Manager for 3ds Max (PySide6 + pymxs)
# Usage inside 3ds Max:  import itq_pm; itq_pm.show()
__version__ = "1.1.0"

def show():
    from . import ui
    return ui.show()
