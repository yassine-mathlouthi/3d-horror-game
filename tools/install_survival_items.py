"""Run with Python 3, then reopen Godot to import the Tri Hard Studio sample."""
from pathlib import Path
from sys import argv
from zipfile import ZipFile


archive = Path(argv[1]) if len(argv) > 1 else (
    Path.home() / "Downloads" / "psx-survival-horror-items-sample-assets.zip"
)
destination = Path(__file__).resolve().parents[1] / "assets" / "psx_survival"
destination.mkdir(parents=True, exist_ok=True)
with ZipFile(archive) as pack:
    prefix = "psx-survival-items-sample/"
    for item in ("battery", "flashlight"):
        # Both meshes share the atlas assigned by survival_model.gd.
        obj = pack.read(f"{prefix}OBJ/item_tool_{item}_01.obj").splitlines()
        geometry = [line for line in obj if not line.startswith((b"mtllib ", b"usemtl "))]
        (destination / f"{item}.obj").write_bytes(b"\n".join(geometry) + b"\n")
    (destination / "atlas.png").write_bytes(pack.read(prefix + "Textures/atlas.png"))
    (destination / "LICENSE.txt").write_bytes(pack.read(prefix + "LICENSE.txt"))
print(f"Installed flashlight and battery in {destination}")
