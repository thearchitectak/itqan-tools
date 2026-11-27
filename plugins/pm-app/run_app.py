# Entry point of the standalone app (also used by PyInstaller).
import os, sys
here = os.path.dirname(os.path.abspath(getattr(sys, "_MEIPASS", None) or __file__))
for p in (here, os.path.join(here, "..", "max-pm", "python")):
    if os.path.isdir(p) and p not in sys.path:
        sys.path.insert(0, p)
from itq_app.main import run
sys.exit(run())
