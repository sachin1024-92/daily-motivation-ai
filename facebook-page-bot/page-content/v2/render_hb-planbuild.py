"""House Builder group "hb-planbuild": re-renders all PLAN-BUILD REEL posts.

    python3 render_hb-planbuild.py          # all posts of this group
    python3 render_hb-planbuild.py 2 12     # only posts 2 and 12

Thin wrapper around render_planbuild.main (kept as the importable module).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from render_planbuild import main  # noqa: E402

if __name__ == "__main__":
    main()
