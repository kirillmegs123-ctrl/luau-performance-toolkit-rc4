#!/usr/bin/env python3
"""Package the explicit release allowlist without host metadata."""
import argparse
import hashlib
from pathlib import Path, PurePosixPath
import zipfile

ROOT = Path(__file__).resolve().parents[1]
def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    args = parser.parse_args()
    names = (ROOT / "RELEASE_FILES.txt").read_text(encoding="utf-8").splitlines()
    if not names or len(set(names)) != len(names):
        raise SystemExit("invalid release manifest")
    paths = []
    for name in sorted(names):
        rel = PurePosixPath(name)
        path = ROOT / rel
        if rel.is_absolute() or ".." in rel.parts or rel.as_posix() != name or not path.is_file() or path.is_symlink() or not path.resolve().is_relative_to(ROOT):
            raise SystemExit(f"unsafe or missing file: {name}")
        paths.append((name, path))
    with zipfile.ZipFile(args.archive, "x", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        for name, path in paths:
            record = zipfile.ZipInfo(name, date_time=(1980, 1, 1, 0, 0, 0))
            record.create_system = 3
            record.external_attr = (0o100644 << 16)
            archive.writestr(record, path.read_bytes(), compress_type=zipfile.ZIP_DEFLATED, compresslevel=9)
    with zipfile.ZipFile(args.archive) as archive:
        for name, path in paths:
            if archive.read(name) != path.read_bytes():
                raise SystemExit(f"archive verification failed: {name}")
    print(f"{hashlib.sha256(args.archive.read_bytes()).hexdigest()}  {args.archive.name}")

if __name__ == "__main__":
    main()
