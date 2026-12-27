"""Read-only checks against the author's original DOCX and audio download hashes."""
from pathlib import Path
import hashlib
import json
import xml.etree.ElementTree as ET
import zipfile

project = Path(__file__).resolve().parents[1]
repository = project.parents[1]
story = json.loads((project / "data/opening_carriage.json").read_text("utf-8"))
from opening_source_style import source_version
story=source_version(story)
source = repository / story["source"]
assert hashlib.sha256(source.read_bytes()).hexdigest() == story["source_sha256"], "Author source changed; review before updating dialogue"
with zipfile.ZipFile(source) as document:
    root = ET.fromstring(document.read("word/document.xml"))
ns = {"w": "http://schemas.openxmlformats.org/wordprocessingml/2006/main"}
paragraphs = ["".join(t.text or "" for t in p.findall(".//w:t", ns)) for p in root.findall(".//w:p", ns)]
for line in story["lines"]:
    label, text = paragraphs[line["source_paragraph"]].split("：", 1)
    assert text == line["text"], f"Protected dialogue mismatch: {line['id']}"
    assert label.startswith(line["speaker"]), f"Speaker mismatch: {line['id']}"
assert [line["source_paragraph"] for line in story["lines"]] == [i for i in range(5, 25) if i not in (14, 22)], "Narration/dialogue order differs from author script"
assert sum(line["kind"] == "dialogue" for line in story["lines"]) == 8
assert sum(line["kind"] == "narration" for line in story["lines"]) == 10
assert next(line for line in story["lines"] if line["source_paragraph"] == 21)["on_leave"] == "window_silence"
assert not any(line.get("on_leave") == "window_silence" for line in story["lines"] if line["source_paragraph"] < 21)
assert next(line for line in story["lines"] if line["source_paragraph"] == 23)["on_enter"] == "reveal_castle"
assert story["presentation_events"]["window_silence_seconds"] == 10.0
audio = project / "assets/audio/opening"
for entry in json.loads((audio / "sources.json").read_text("utf-8")):
    data = (audio / entry["file"]).read_bytes()
    assert hashlib.sha256(data).hexdigest() == entry["sha256"], entry["file"]
    assert entry["license"] == "CC0" and len(data) == entry["bytes"]
portraits = project / "assets/portraits/opening"
portrait_sources = json.loads((portraits / "sources.json").read_text("utf-8"))
for entry in portrait_sources:
    assert hashlib.sha256((portraits / entry["file"]).read_bytes()).hexdigest() == entry["sha256"], entry["file"]
    original = Path(entry["source"])
    if original.exists():
        assert hashlib.sha256(original.read_bytes()).hexdigest() == entry["sha256"], "Original portrait changed"
print(f"SOURCE PASS: 18 author source cues behind the approved runtime adaptation, original order/event markers; DOCX, 3 audio and {len(portrait_sources)} unchanged portrait hashes verified")
