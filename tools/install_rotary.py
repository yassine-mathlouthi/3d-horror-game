"""Install Sonya_LIV's rotary phone and radio, then reopen Godot to import."""
from pathlib import Path
from sys import argv
from zipfile import ZipFile

archive = Path(argv[1]) if len(argv) > 1 else (
    Path.home() / "Downloads" / "Soviet-Horror-Starter-Pack.zip"
)
destination = Path(__file__).resolve().parents[1] / "assets" / "soviet_horror"
destination.mkdir(parents=True, exist_ok=True)
with ZipFile(archive) as pack:
    for name in ("Rotary.glb", "Volna.glb", "LICENSE.txt"):
        (destination / name).write_bytes(pack.read(name))
print(f"Installed rotary telephone and radio in {destination}")
