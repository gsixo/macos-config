import argparse
import json
import os
from pathlib import Path
import subprocess
import sys


def git(*args):
    return subprocess.check_output(["git", *args])


def has_ref(ref):
    return subprocess.run(
        ["git", "rev-parse", "--verify", "--quiet", ref],
        stdout=subprocess.DEVNULL,
        check=False,
    ).returncode == 0


def changed_files():
    if has_ref("HEAD"):
        base = "HEAD"
        for ref in ("origin/main", "main"):
            if has_ref(ref):
                base = git("merge-base", "HEAD", ref).decode().strip()
                break
        tracked = git("diff", "--no-renames", "--name-only", "-z", base, "--")
    else:
        tracked = git("ls-files", "--cached", "-z")
    untracked = git("ls-files", "--others", "--exclude-standard", "-z")
    return {Path(os.fsdecode(name)) for name in (tracked + untracked).split(b"\0") if name}


def check_formatting(files):
    print(f"Go-файлов для проверки gofmt: {len(files)}", flush=True)
    failed = False
    for path in sorted(files):
        result = subprocess.run(
            ["gofmt", "-l", os.path.join(".", path)],
            stdout=subprocess.PIPE,
            check=False,
        )
        if result.stdout:
            print(os.fsdecode(result.stdout), end="")
        failed |= bool(result.returncode or result.stdout)
    if not files:
        print("Изменённых Go-файлов для проверки нет.")
    elif not failed:
        print("Все изменённые Go-файлы отформатированы.")
    return int(failed)


def packages_with_dependents(directories):
    listing = subprocess.check_output(["go", "list", "-json", "./..."], text=True).strip()
    decoder = json.JSONDecoder()
    packages = []
    while listing:
        package, end = decoder.raw_decode(listing)
        packages.append(package)
        listing = listing[end:].lstrip()
    changed = {
        package["ImportPath"]
        for package in packages
        if Path(package["Dir"]).resolve() in directories
    }

    dependents = {}
    for package in packages:
        imports = package.get("Imports", []) + package.get("TestImports", []) + package.get("XTestImports", [])
        for imported in imports:
            dependents.setdefault(imported, set()).add(package["ImportPath"])

    pending = list(changed)
    while pending:
        newly_affected = dependents.get(pending.pop(), set()) - changed
        changed.update(newly_affected)
        pending.extend(newly_affected)

    return sorted(changed)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("check", choices=("test", "vet", "test-dependents", "format"), nargs="?", default="test")
    parser.add_argument("--race", action="store_true")
    args = parser.parse_args()
    if args.race and args.check not in ("test", "test-dependents"):
        parser.error("--race применяется только к тестам")

    os.chdir(os.fsdecode(git("rev-parse", "--show-toplevel").removesuffix(b"\n")))
    files = changed_files()
    go_files = {path for path in files if path.suffix == ".go"}
    if args.check == "format":
        return check_formatting({path for path in go_files if path.is_file()})
    if not Path("go.mod").is_file():
        sys.exit("Для этой задачи go.mod должен находиться в корне репозитория.")

    module_changed = files.intersection(map(Path, ("go.mod", "go.sum", "go.work", "go.work.sum")))
    if module_changed or any(not path.is_file() for path in go_files):
        packages = ["./..."]
    elif args.check == "test-dependents" and go_files:
        packages = packages_with_dependents({path.parent.resolve() for path in go_files})
        if not packages:
            print("Изменённые Go-файлы не входят в доступные пакеты.")
            return 0
    else:
        packages = sorted({"." if path.parent == Path(".") else f"./{path.parent}" for path in go_files})

    if not packages:
        print("Изменений в Go-файлах нет.")
        return 0

    print(f"Изменённых Go-файлов: {len(go_files)}", flush=True)
    if packages != ["./..."]:
        print(f"Пакетов для проверки: {len(packages)}", flush=True)
    command = ["go", "vet" if args.check == "vet" else "test"]
    if args.race:
        command.append("-race")
    print(f"{' '.join(command)}: {', '.join(packages)}", flush=True)
    return subprocess.call([*command, *packages])


if __name__ == "__main__":
    sys.exit(main())
