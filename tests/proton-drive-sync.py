"""Exercise real rclone bisync against disposable local filesystems, never Proton."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile


def main(script):
    env = {key: value for key, value in os.environ.items() if not key.startswith("RCLONE_")}
    with tempfile.TemporaryDirectory(prefix="proton-sync-test-") as temporary:
        root = Path(temporary)
        local, remote, state = (root / name for name in ("local files", "cloud files", "state"))
        for directory in (local, remote, state):
            directory.mkdir()
        config = root / "rclone.conf"
        config.write_text("")
        env.update(HOME=str(root), XDG_CACHE_HOME=str(root / "cache"))

        def run(mode, remote_path=remote, expect_success=True):
            result = subprocess.run(
                ["bash", script, mode, str(local), str(remote_path), str(state), str(config)],
                env=env, capture_output=True, text=True, timeout=60,
            )
            assert (result.returncode == 0) == expect_success, result.stdout + result.stderr
            return result

        def files(directory):
            return {str(path.relative_to(directory)): path.read_bytes()
                    for path in directory.rglob("*") if path.is_file()}

        def archived(name, content):
            return any(path.read_text() == content for path in (state / "backups").rglob(name))

        # Initial reconciliation must not silently overwrite a local name collision.
        (local / "collision.txt").write_text("unsynced local version")
        (remote / "collision.txt").write_text("existing cloud version")
        (remote / "checksum.txt").write_text("original")
        for index in range(8):
            (remote / f"stable-{index}.txt").write_text(f"keep {index}")
        before_local, before_remote = files(local), files(remote)
        run("sync", expect_success=False)
        assert files(local) == before_local and files(remote) == before_remote
        assert not (state / "initialized").exists()

        run("initialize", remote_path="missing-remote:", expect_success=False)
        assert not (state / "initialized").exists()
        assert (local / "collision.txt").read_text() == "unsynced local version"
        run("initialize")
        assert (local / "collision.txt").read_text() == "existing cloud version"
        assert archived("collision.txt", "unsynced local version")
        assert (state / "initialized").is_file()
        before_local, before_remote = files(local), files(remote)
        run("initialize", expect_success=False)
        assert files(local) == before_local and files(remote) == before_remote

        # Content-only edits must propagate even when size and mtime are unchanged.
        changed = local / "checksum.txt"
        previous = changed.stat()
        changed.write_text("modified")
        os.utime(changed, ns=(previous.st_atime_ns, previous.st_mtime_ns))
        (local / "upload.txt").write_text("local addition")
        (remote / "download.txt").write_text("cloud addition")
        (local / "empty directory").mkdir()
        run("sync")
        assert (remote / "checksum.txt").read_text() == "modified"
        assert (remote / "upload.txt").read_text() == "local addition"
        assert (local / "download.txt").read_text() == "cloud addition"
        assert (remote / "empty directory").is_dir()

        # Concurrent edits must retain both versions on both sides.
        (local / "checksum.txt").write_text("local conflict")
        (remote / "checksum.txt").write_text("cloud conflict")
        run("sync")
        for directory in (local, remote):
            contents = {path.read_text() for path in directory.glob("checksum.txt*")}
            assert {"local conflict", "cloud conflict"} <= contents

        # Deletions propagate, but cloud-side deletion retains a local recovery copy.
        (local / "upload.txt").unlink()
        (remote / "download.txt").unlink()
        run("sync")
        assert not (remote / "upload.txt").exists()
        assert not (local / "download.txt").exists()
        assert archived("download.txt", "cloud addition")
        assert archived("collision.txt", "unsynced local version")

        # Missing access marker must not be recreated by a normal sync.
        marker = local / ".proton-drive-sync-check"
        marker_content = marker.read_bytes()
        marker.unlink()
        before_local, before_remote = files(local), files(remote)
        run("sync", expect_success=False)
        assert files(local) == before_local and files(remote) == before_remote
        marker.write_bytes(marker_content)

        # Large local deletion must not wipe the remote or silently resync files back.
        for path in local.glob("stable-*.txt"):
            path.unlink()
        before_local, before_remote = files(local), files(remote)
        run("sync", expect_success=False)
        assert files(local) == before_local and files(remote) == before_remote

    print("Proton sync: initialization backups, checksum edits, two-way changes, conflicts, deletion/access guards passed")


if __name__ == "__main__":
    main(sys.argv[1])
