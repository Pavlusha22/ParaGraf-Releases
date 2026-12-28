"""Combine a compiled ParaGraf application with the locked Windows runtime."""

import os
import py_compile
import re
import shutil
import subprocess
import sys
import tempfile
from hashlib import sha256
from pathlib import Path
from urllib.request import urlretrieve
from zipfile import ZipFile

PYTHON = "https://www.python.org/ftp/python/3.12.10/python-3.12.10-embed-amd64.zip"
HASH = "4acbed6dd1c744b0376e3b1cf57ce906f9dc9e95e68824584c8099a63025a3c3"


def include(file):
    parts = file.parts
    if (
        parts[0] == "bin"
        or any(x in parts for x in ("__pycache__", "tests", "test", "include"))
        or file.suffix in (".lib", ".pyi", ".pyc", ".pdb")
    ):
        return False
    if parts[0] == "PySide6":
        if len(parts) > 2:
            if parts[1] == "translations":
                return file.name in {"qtbase_ru.qm", "qtbase_uk.qm"}
            if parts[1] == "plugins":
                return parts[2] in (
                    "imageformats",
                    "iconengines",
                    "platforms",
                    "styles",
                )
            return parts[1] == "support"
        if file.name.startswith("Qt"):
            return file.stem.replace("Qt6", "Qt") in (
                "QtCore",
                "QtGui",
                "QtWidgets",
                "QtSvg",
                "QtSvgWidgets",
                "QtNetwork",
                "QtOpenGL",
                "QtPrintSupport",
            )
        return (
            file.suffix in (".py", ".dll", ".conf")
            and file.name != "pyside6qml.abi3.dll"
        )
    return True


def bundle_telegram(dest):
    # Distribution is explicit. These two app values can be extracted from the
    # installer. Never accept a user's session, database key or password here.
    number = os.environ.get("PARAGRAF_TG_API_ID", "")
    code = os.environ.get("PARAGRAF_TG_API_HASH", "")
    if not (
        re.fullmatch("[1-9][0-9]{0,9}", number)
        and int(number) < 2**31
        and re.fullmatch("[a-fA-F0-9]{32}", code)
    ):
        raise ValueError("Missing or invalid Telegram application registration")
    if sys.version_info[:2] != (3, 12):
        raise RuntimeError("Use CPython 3.12")
    with tempfile.TemporaryDirectory() as temp:
        source = Path(temp) / "_app.py"
        source.write_text(f"REGISTRATION = {(number, code)!r}\n", encoding="ascii")
        py_compile.compile(
            str(source),
            cfile=str(dest / "paragraf/telegram/_app.pyc"),
            dfile="paragraf/telegram/_app.py",
            doraise=True,
            invalidation_mode=py_compile.PycInvalidationMode.UNCHECKED_HASH,
        )


def prepare(folder, *, telegram_app=False):
    embed = folder / "embed.zip"
    if not embed.exists():
        urlretrieve(PYTHON, embed)
    if sha256(embed.read_bytes()).hexdigest() != HASH:
        raise ValueError("CPython")
    deps = folder / "dependencies"
    if not deps.exists():
        subprocess.run(
            [
                sys.executable,
                "-m",
                "pip",
                "install",
                "--only-binary=:all:",
                "--no-compile",
                "--target",
                str(deps),
                "--platform",
                "win_amd64",
                "--python-version",
                "312",
                "--no-deps",
                "--require-hashes",
                "-r",
                str(Path(__file__).with_name("windows.lock")),
            ],
            check=True,
        )
    dest = folder / "app"
    if dest.exists():
        if not (dest / ".pg-runtime").exists():
            raise ValueError("unexpected build folder")
        shutil.rmtree(dest)
    dest.mkdir()
    with ZipFile(embed) as bundle:
        bundle.extractall(dest)
    for path in deps.rglob("*"):
        rel = path.relative_to(deps)
        if not path.is_file() or not include(rel):
            continue
        target = dest / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(path, target)
    for dll in ("vcruntime140.dll", "vcruntime140_1.dll", "msvcp140.dll"):
        shutil.copyfile(dest / "PySide6" / dll, dest / dll)
    (dest / "python312._pth").write_text("python312.zip\n.\nimport site\n")
    with ZipFile(folder / "application.zip") as archive:
        archive.extractall(dest)
    for name in (
        "pythonw.exe",
        "tdjson/tdjson_ext.cp312-win_amd64.pyd",
        "segno/__init__.py",
        "paragraf/telegram/direct.pyc",
        "PySide6/plugins/platforms/qwindows.dll",
        "playwright/driver/node.exe",
        "playwright/driver/package/cli.js",
        "paragraf/__main__.pyc",
        "numpy/__init__.py",
        "tzdata/zoneinfo/Europe/Kyiv",
    ):
        if not (dest / name).exists():
            raise RuntimeError(name)
    if not any((dest / "tdjson.libs").glob("tdjson-*.dll")):
        raise RuntimeError("tdjson.dll")
    if telegram_app:
        bundle_telegram(dest)
    if sys.platform == "win32":
        probe = (
            "import tdjson, segno, json\n"
            "from paragraf.telegram.native import protect\n"
            "assert protect(protect(b'test'), True) == b'test'\n"
            "segno.make_qr('test')\n"
            "request = dict(text='test', **{'@type': 'getTextEntities'})\n"
            "assert json.loads(tdjson.td_execute(json.dumps(request).encode()))['@type'] == 'textEntities'"
        )
        subprocess.run([str(dest / "python.exe"), "-c", probe], cwd=dest, check=True)


if __name__ == "__main__":
    prepare(Path(sys.argv[1]).resolve(), telegram_app="--telegram-app" in sys.argv[2:])
