"""Exercise the generated hook in disposable repositories, never the real index."""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile


def main(hook):
    env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
    env.update(GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_SYSTEM=os.devnull)
    with tempfile.TemporaryDirectory(prefix="git-hook-test-") as temporary:
        root = Path(temporary)
        empty_template = root / "empty-template"
        empty_template.mkdir()
        commands = root / "bin"
        commands.mkdir()
        formatter = commands / "black"
        formatter.write_text(
            f"#!{shutil.which('bash')}\n"
            'for file; do :; done\n'
            '[[ "$file" != ./z-fail.py ]] || exit 7\n'
            '[[ "$file" != -* ]] || exit 8\n'
            'printf "formatted\\n" > "$file"\n'
        )
        formatter.chmod(0o755)
        env["PATH"] = str(commands) + os.pathsep + env["PATH"]

        def repository(name):
            path = root / name
            path.mkdir()
            subprocess.run(
                ["git", "init", "-q", "--template=" + str(empty_template), str(path)],
                env=env, check=True,
            )
            return path

        def git(path, *args):
            return subprocess.check_output(["git", *args], cwd=path, env=env)

        def run(path):
            return subprocess.run(
                ["bash", hook], cwd=path, env=env, capture_output=True,
            )

        full = repository("full")
        unusual = "file with\na newline.py"
        (full / unusual).write_text("unformatted\n")
        git(full, "add", "--", unusual)
        assert run(full).returncode == 0
        assert git(full, "show", ":" + unusual) == b"formatted\n"

        literal = repository("literal")
        (literal / "literal[1].py").write_text("staged\n")
        git(literal, "--literal-pathspecs", "add", "--", "literal[1].py")
        (literal / "literal1.py").write_text("untracked\n")
        assert run(literal).returncode == 0
        assert git(literal, "ls-files", "-z") == b"literal[1].py\0"
        assert git(literal, "show", ":literal[1].py") == b"formatted\n"
        assert (literal / "literal1.py").read_text() == "untracked\n"

        dash = repository("dash")
        (dash / "-option.py").write_text("staged\n")
        git(dash, "add", "--", "-option.py")
        assert run(dash).returncode == 0
        assert git(dash, "show", ":-option.py") == b"formatted\n"

        symlink = repository("symlink")
        target = root / "external.py"
        target.write_text("outside repository\n")
        (symlink / "link.py").symlink_to(target)
        git(symlink, "add", "link.py")
        index_before = git(symlink, "write-tree")
        assert run(symlink).returncode == 0
        assert target.read_text() == "outside repository\n"
        assert git(symlink, "write-tree") == index_before

        partial = repository("partial")
        for name in ("a.py", "z[1].py"):
            (partial / name).write_text("staged\n")
        git(partial, "add", ".")
        (partial / "z[1].py").write_text("unstaged\n")
        index_before = git(partial, "write-tree")
        result = run(partial)
        assert result.returncode != 0 and b"partially staged" in result.stderr
        assert git(partial, "write-tree") == index_before
        assert (partial / "a.py").read_text() == "staged\n"
        assert (partial / "z[1].py").read_text() == "unstaged\n"

        failure = repository("failure")
        (failure / "a.py").write_text("unformatted\n")
        (failure / "z-fail.py").write_text("fails\n")
        git(failure, "add", ".")
        index_before = git(failure, "write-tree")
        assert run(failure).returncode != 0
        assert (failure / "a.py").read_text() == "formatted\n"
        assert git(failure, "write-tree") == index_before
        assert run(root).returncode != 0  # Failed path discovery outside a repo

        delegated = repository("delegated")
        (delegated / "a.py").write_text("staged\n")
        git(delegated, "add", "a.py")
        (delegated / "a.py").write_text("unstaged\n")
        (delegated / "treefmt.nix").touch()
        assert run(delegated).returncode == 0
        assert git(delegated, "show", ":a.py") == b"staged\n"

        missing = repository("missing")
        (missing / "a.missing").write_text("unchanged\n")
        git(missing, "add", "a.missing")
        assert run(missing).returncode == 0
        assert git(missing, "show", ":a.missing") == b"unchanged\n"
    print("Git hook: formatting, literal/dash paths, symlinks, partial staging, failure, delegation, missing formatter passed")


if __name__ == "__main__":
    main(str(Path(sys.argv[1]).resolve()))
