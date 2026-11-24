"""Build the Dendro shop buttons and Nahida's passive art with Button Manager Clear."""

from pathlib import Path
import argparse
import shutil
import re
import subprocess
import tempfile
import time

from PIL import Image, ImageOps
from build_item_icons import BTN_DIR, DIS_DIR, write_blp1


ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets/item_icons_src/dendro"
GOLD = {"ThousandFloatingDreamsEvolved", "SogyoNoKotowariEvolved"}


def render(manager, work, inputs, passive):
    app = work / ("passive" if passive else "normal")
    shutil.copytree(manager, app)
    config = app / "ButtonManager.ini"
    settings = config.read_bytes().decode("cp1251")
    for name, value in {
        "AutoBorder": "1", "AndSave": "1", "AutoCreateDis": "1", "AddBorderTags": "1",
        "BorderType": "2" if passive else "0", "DefFormat": "3",
        "BorderFolder": str(app / "custom") + "\\",
    }.items():
        settings, count = re.subn(r"(?m)^" + name + r"=[^\r\n]*", lambda _: name + "=" + value, settings)
        if count != 1:
            raise ValueError(f"Unexpected Button Manager setting: {name}")
    config.write_bytes(settings.encode("cp1251"))
    prefixes = ("PAS", "DISPAS") if passive else ("BTN", "DISBTN")
    outputs = {
        key: tuple(app / (prefix + stem + ".blp") for prefix in prefixes)
        for key, (stem, _) in inputs.items()
    }
    startup = subprocess.STARTUPINFO()
    startup.dwFlags |= subprocess.STARTF_USESHOWWINDOW
    startup.wShowWindow = 0
    processes = []
    try:
        for stem, source in inputs.values():
            with Image.open(source) as art:
                art.convert("RGB").resize((64, 64), Image.Resampling.LANCZOS).save(app / (stem + ".tga"))
            processes.append(subprocess.Popen([str(app / "ButtonManager.exe"), str(app / (stem + ".tga"))],
                                               cwd=app, startupinfo=startup))
        deadline = time.monotonic() + 45
        while not all(p.exists() and p.stat().st_size > 128 for pair in outputs.values() for p in pair):
            if time.monotonic() >= deadline:
                missing = [p.name for pair in outputs.values() for p in pair if not p.exists()]
                raise RuntimeError(f"Button Manager did not export {missing}")
            time.sleep(0.10)
        time.sleep(0.50)
        for key, pair in outputs.items():
            stem, _ = inputs[key]
            for index, (path, folder, prefix) in enumerate(zip(pair, (BTN_DIR, DIS_DIR), ("BTN", "DISBTN"))):
                destination = ROOT / "assets" / folder / (prefix + stem + ".blp")
                with Image.open(path) as art:
                    art.load()
                    if art.size != (64, 64):
                        raise ValueError(f"Unexpected size: {path.name}")
                    if key in GOLD:
                        with Image.open(ART.parent / "gold_frame.png") as original:
                            frame = original.convert("RGBA")
                        if index:
                            mask = frame.getchannel("A")
                            frame = ImageOps.grayscale(frame.convert("RGB")).convert("RGBA")
                            frame.putalpha(mask)
                        canvas = art.convert("RGBA")
                        canvas.alpha_composite(frame)
                        write_blp1(canvas, destination)
                    else:
                        destination.parent.mkdir(parents=True, exist_ok=True)
                        shutil.copyfile(path, destination)
    finally:
        for process in processes:
            if process.poll() is None:
                process.terminate()
                process.wait(timeout=5)
    return len(outputs) * 2


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--button-manager", type=Path, default=Path(r"D:\WoS Requirment\Button Manager Clear"))
    args = cli.parse_args()
    inputs = {path.stem: ("Item_" + path.stem, path) for path in sorted(ART.glob("*.png"))}
    inputs["ThousandFloatingDreamsEvolved"] = ("Item_ThousandFloatingDreamsEvolved", ART / "ThousandFloatingDreams.png")
    passive = {"NahidaF": ("Hero_Nahida_F", ROOT / "assets/nahida_icons_src/Hero_Nahida_F.tga")}
    with tempfile.TemporaryDirectory(prefix="dendro-button-manager-", dir=ROOT / "_build") as work:
        count = render(args.button_manager, Path(work), inputs, False)
        count += render(args.button_manager, Path(work), passive, True)
    print(f"Button Manager Clear: {count} verified BLP exports")


if __name__ == "__main__":
    main()
