"""Shared helpers for the OSFSeduce.esm edit tools: serialize the plugin to YAML with Spriggit, edit, rebuild."""
import argparse, os, shutil, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PACKAGE_VERSION = "0.40.1"
QUEST = os.path.join("Quests", "SeduceMainQuest - 000819_OSFSeduce.esm")


def arguments(description):
    parser = argparse.ArgumentParser(description=description)
    parser.add_argument("--input", default=os.path.join(ROOT, "OSFSeduce.esm"))
    parser.add_argument("--output", default=os.path.join(ROOT, "OSFSeduce.esm"))
    parser.add_argument("--spriggit", default=os.path.join(os.path.dirname(ROOT), "Tools", "Spriggit", "Spriggit.CLI.exe"))
    parser.add_argument("--data", default=r"C:\Program Files (x86)\Steam\steamapps\common\Starfield\Data")
    return parser.parse_args()


def spriggit(exe, *args):
    result = subprocess.run([exe, *args], capture_output=True, text=True)
    if result.returncode != 0:
        sys.exit("Spriggit failed:\n" + result.stdout[-3000:] + result.stderr[-3000:])


def replace_once(path, old, new):
    with open(path, encoding="utf-8", newline="") as handle:
        text = handle.read()
    crlf = "\r\n" in text
    text = text.replace("\r\n", "\n")
    if text.count(old) != 1:
        sys.exit(f"{os.path.basename(path)}: expected exactly one match for the block starting {old.splitlines()[0]!r}")
    text = text.replace(old, new)
    with open(path, "w", encoding="utf-8", newline="") as handle:
        handle.write(text.replace("\n", "\r\n") if crlf else text)


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as handle:
        handle.write(text)


def run(description, done_marker, edit):
    """Serialize, skip if done_marker (a path inside the YAML tree) exists, call edit(tree), rebuild."""
    args = arguments(description)
    work = tempfile.mkdtemp(prefix="osfseduce-esm-")
    try:
        tree = os.path.join(work, "yaml")
        spriggit(args.spriggit, "serialize", "--InputPath", args.input, "--OutputPath", tree, "--GameRelease", "Starfield",
                 "--PackageName", "Spriggit.Yaml", "--PackageVersion", PACKAGE_VERSION, "--DataFolder", args.data)
        if os.path.exists(os.path.join(tree, done_marker)):
            print("Already applied; nothing to do.")
            return
        edit(tree)
        built = os.path.join(work, "OSFSeduce.esm")
        spriggit(args.spriggit, "deserialize", "--InputPath", tree, "--OutputPath", built, "--DataFolder", args.data)
        shutil.copyfile(built, args.output)
        print(f"Wrote {args.output}")
    finally:
        shutil.rmtree(work, ignore_errors=True)
