import os
import platform
import re
import subprocess
import sys
import tempfile
import time
from pathlib import Path


def run(command: list[str], *, timeout: int = 30) -> str:
    result = subprocess.run(
        command,
        check=True,
        capture_output=True,
        text=True,
        timeout=timeout,
    )
    return result.stdout


def launch_and_check_window(app_path: str) -> None:
    process = subprocess.Popen(
        [app_path],
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
    )
    try:
        for _ in range(30):
            if process.poll() is not None:
                output, _ = process.communicate()
                raise RuntimeError(
                    f"Fireworks exited with {process.returncode} before opening "
                    f"a window:\n{output}"
                )

            windows = subprocess.run(
                ["xwininfo", "-root", "-tree"],
                capture_output=True,
                text=True,
                timeout=5,
            )
            if re.search(r'"fireworks"', windows.stdout, re.IGNORECASE):
                print("Fireworks window opened successfully under Xvfb.")
                return
            time.sleep(0.5)

        process.terminate()
        try:
            output, _ = process.communicate(timeout=5)
        except subprocess.TimeoutExpired:
            process.kill()
            output, _ = process.communicate()
        raise RuntimeError(f"Fireworks did not open a window:\n{output}")
    finally:
        if process.poll() is None:
            process.terminate()
            try:
                process.wait(timeout=5)
            except subprocess.TimeoutExpired:
                process.kill()
                process.wait()
        if process.stdout:
            process.stdout.close()


def verify_package(deb_path: Path) -> None:
    with tempfile.TemporaryDirectory(prefix="fireworks-deb-test-") as temp:
        root = Path(temp)
        run(["dpkg-deb", "--extract", str(deb_path.resolve()), temp])

        app = root / "opt/fireworks/fireworks"
        desktop_file = root / "usr/share/applications/fireworks.desktop"
        assert app.is_file() and os.access(app, os.X_OK), "Missing executable"
        assert (root / "opt/fireworks/lib/libapp.so").is_file()
        assert (root / "opt/fireworks/lib/libflutter_linux_gtk.so").is_file()
        assert (
            root / "usr/share/icons/hicolor/256x256/apps/fireworks.png"
        ).is_file()

        run(["desktop-file-validate", str(desktop_file)])
        desktop_entry = desktop_file.read_text(encoding="utf-8")
        assert "Exec=fireworks %U" in desktop_entry

        dependencies = run(["ldd", str(app)])
        assert "not found" not in dependencies, dependencies

        if platform.machine() == "x86_64":
            notes = run(["readelf", "-n", str(app)])
            assert "x86-64-baseline" in notes, notes
            assert not re.search(r"x86-64-v[234]", notes), notes

        launch_output = run(
            [
                "xvfb-run",
                "-a",
                sys.executable,
                str(Path(__file__).resolve()),
                "--launch",
                str(app),
            ],
            timeout=30,
        )
        if launch_output:
            print(launch_output, end="")


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "--launch":
        launch_and_check_window(sys.argv[2])
    elif len(sys.argv) == 2:
        verify_package(Path(sys.argv[1]))
    else:
        raise SystemExit(f"Usage: {sys.argv[0]} <package.deb>")
