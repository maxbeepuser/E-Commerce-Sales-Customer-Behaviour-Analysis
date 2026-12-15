"""Restore the SQLite database from the repository. Python standard library only."""
import hashlib
import io
from pathlib import Path
import zipfile

root = Path(__file__).resolve().parent
target = root / "retail.sqlite"
expected = "fa1ee4504de9d7a1a2a95d6ee23ce76dc063e4f8ef1ea99d4bc2b130f80d6c76"
parts = [root / "data" / f"retail.zip.part-{i:02d}" for i in range(9)]
with zipfile.ZipFile(io.BytesIO(b"".join(p.read_bytes() for p in parts))) as archive:
    data = archive.read("retail.sqlite")
if hashlib.sha256(data).hexdigest() != expected:
    raise SystemExit("Checksum mismatch. Download a fresh copy of the project.")
if target.exists():
    if hashlib.sha256(target.read_bytes()).hexdigest() != expected:
        raise SystemExit("A different retail.sqlite exists. Move it before restoring.")
else:
    with target.open("xb") as output:
        output.write(data)
print("Verified database", target)
