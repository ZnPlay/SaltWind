"""Subset the bundled static Noto font in the player build only."""
from pathlib import Path

from fontTools import subset
from fontTools.pens.recordingPen import RecordingPen
from fontTools.ttLib import TTFont

# FreeType uses these CJK characters as stroke and alignment references, even
# when they aren't displayed. See afscript.h and afblue.c in Godot 4.8.
HINTING = (
    "田囗个为主事些人他以们你來例個們军別别到制前动動即同吗吧听呢和品响嗎因地增大她學它"
    "对将將對就已师師席年得情想意愿我或指收政断斯新斷既时明星是時景最會有朝期来构样樣民"
    "沒没為然照物特现現球理生用當看眼着确种第經置者能自舰著裡要說調说谁调費费起軍过还这"
    "进這通進過道還那都配里開間间际陈限除陳随際隨雷露面顾齊"
)


def subset_font(root: Path, target: Path):
    source = root / "assets/fonts/NotoSansTC-SemiBold.ttf"
    font = TTFont(source, recalcTimestamp=False)
    cmap = font.getBestCmap()
    paths = [root / "project.godot"]
    for directory in ("game", "ui", "settings", "data"):
        paths.extend(p for p in (root / directory).rglob("*")
                     if p.suffix in {".gd", ".tscn", ".tres", ".json", ".gdshader"})
    text = set()
    for path in paths:
        text.update(path.read_text(encoding="utf-8"))
    required = {ord(c) for c in text if c not in "\n\r\t"}
    missing = required.difference(cmap)
    if missing:
        raise ValueError(f"Missing game glyphs: {sorted(map(chr, missing))}")
    # Keep symbols, key names, punctuation and non-CJK scripts for bindings.
    keep = required | set(map(ord, HINTING)).intersection(cmap)
    keep.update(c for c in cmap if c < 0x3400 or 0xA000 <= c < 0xF900 or 0xFE00 <= c <= 0x1FFFF)
    options = subset.Options()
    options.layout_features = ["*"]
    options.name_IDs = ["*"]
    options.name_languages = ["*"]
    options.name_legacy = True
    options.notdef_outline = True
    builder = subset.Subsetter(options=options)
    builder.populate(unicodes=keep)
    builder.subset(font)
    font.save(target)
    original = TTFont(source)
    delivered = TTFont(target)
    selected = delivered.getBestCmap()
    if not keep.issubset(selected):
        raise ValueError("Font subsetting removed a required character")
    old, new = original.getGlyphSet(), delivered.getGlyphSet()
    for code in keep:
        a, b = old[cmap[code]], new[selected[code]]
        left, right = RecordingPen(), RecordingPen()
        a.draw(left)
        b.draw(right)
        if (left.value, a.width, a.height) != (right.value, b.width, b.height):
            raise ValueError(f"Character changed in player font: U+{code:04X}")
    print(f"Checked {len(keep)} glyphs, including {len(required)} game characters")
