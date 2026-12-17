"""Launch a packaged Flutter Windows release and exercise its actual window."""
import ctypes as c
from ctypes import wintypes as w
from pathlib import Path
import shutil
import struct
import subprocess
import tempfile
import time


def release_directory(build):
    candidates = list(build.glob("*/runner/Release/*_native.exe"))
    if len(candidates) != 1:
        raise RuntimeError(f"Expected one Windows release application, found {candidates}")
    exe = candidates[0]
    for name in ("flutter_windows.dll", "data/app.so", "data/icudtl.dat",
                 "data/flutter_assets/AssetManifest.bin"):
        path = exe.parent / name
        if not path.is_file() or not path.stat().st_size:
            raise RuntimeError(f"Missing release file {path}")
    return exe


def frame(hwnd, width, height):
    """Copy the app client area only, excluding the desktop and title bar."""
    user = c.WinDLL("user32", use_last_error=True)
    gdi = c.WinDLL("gdi32", use_last_error=True)

    def func(lib, name, result, *args):
        f = getattr(lib, name)
        f.argtypes = args
        f.restype = result
        return f

    handle, integer = w.HANDLE, c.c_int
    # Include the Flutter surface. A child DC can be clipped or unreadable.
    get_dc = func(user, "GetDCEx", handle, handle, handle, w.DWORD)
    release = func(user, "ReleaseDC", integer, handle, handle)
    compatible = func(gdi, "CreateCompatibleDC", handle, handle)
    delete_dc = func(gdi, "DeleteDC", w.BOOL, handle)
    delete = func(gdi, "DeleteObject", w.BOOL, handle)
    select = func(gdi, "SelectObject", handle, handle, handle)
    dib = func(gdi, "CreateDIBSection", handle, handle, c.c_void_p, w.UINT,
               c.POINTER(c.c_void_p), handle, w.DWORD)
    blit = func(gdi, "BitBlt", w.BOOL, handle, integer, integer, integer,
                integer, handle, integer, integer, w.DWORD)
    flush = func(gdi, "GdiFlush", w.BOOL)
    pixels = c.c_void_p()
    # Top-down, uncompressed BGRA. The file and memory layouts are identical.
    size = width * height * 4
    header = struct.pack("<IiiHH6I", 40, width, -height, 1, 32, 0, size, 0, 0, 0, 0)
    src = get_dc(hwnd, None, 2)  # DCX_CACHE
    dest = bitmap = original = None
    try:
        if src:
            dest = compatible(src)
        if dest:
            bitmap = dib(src, header, 0, c.byref(pixels), None, 0)
        if bitmap:
            original = select(dest, bitmap)
        if not original or not blit(dest, 0, 0, width, height, src, 0, 0, 0x00CC0020):
            raise RuntimeError(f"Cannot read client pixels (Win32 error {c.get_last_error()})")
        flush()
        return header, c.string_at(pixels, size)
    finally:
        if original:
            select(dest, original)
        if bitmap:
            delete(bitmap)
        if dest:
            delete_dc(dest)
        if src:
            release(hwnd, src)


def check_frame(hwnd, width, height, output):
    # WM_NULL only establishes responsiveness. A blank accelerated surface
    # can acknowledge it while displaying no text, icons or controls.
    deadline = time.monotonic() + 15
    while True:
        time.sleep(0.5)
        header, pixels = frame(hwnd, width, height)
        green = pixels[1::4]
        # Require contrast in multiple rows, ignoring one-off border pixels.
        rows = 0
        for y in range(8, height - 8, 4):
            line = green[y * width + 8:(y + 1) * width - 8]
            if line and max(line) - min(line) >= 64:
                rows += 1
        visible = rows >= 12 and len(set(green)) >= 16
        if visible or time.monotonic() >= deadline:
            output.parent.mkdir(parents=True, exist_ok=True)
            output.write_bytes(struct.pack("<2sIHHI", b"BM", 54 + len(pixels), 0, 0, 54)
                               + header + pixels)
            if not visible:
                raise RuntimeError(f"No rendered controls at {width} pixels. Inspect {output}")
            return


def check_window(exe, output):
    user = c.WinDLL("user32", use_last_error=True)
    callback = c.WINFUNCTYPE(w.BOOL, w.HWND, w.LPARAM)

    def api(name, *types):
        f = getattr(user, name)
        f.argtypes = types
        f.restype = w.BOOL
        return f

    windows = api("EnumWindows", callback, w.LPARAM)
    visible = api("IsWindowVisible", w.HWND)
    owner = api("GetWindowThreadProcessId", w.HWND, c.POINTER(w.DWORD))
    class_name = api("GetClassNameW", w.HWND, w.LPWSTR, c.c_int)
    move = api("MoveWindow", w.HWND, *([c.c_int] * 4), w.BOOL)
    rect = api("GetClientRect", w.HWND, c.POINTER(w.RECT))
    post = api("PostMessageW", w.HWND, w.UINT, w.WPARAM, w.LPARAM)
    # WM_NULL is acknowledged by a responsive window on its own event loop.
    ping = api("SendMessageTimeoutW", w.HWND, w.UINT, w.WPARAM, w.LPARAM,
               w.UINT, w.UINT, c.POINTER(c.c_size_t))
    ping.restype = w.LPARAM
    handle = None

    @callback
    def visit(hwnd, _):
        nonlocal handle
        pid = w.DWORD()
        owner(hwnd, c.byref(pid))
        if pid.value == app.pid and visible(hwnd):
            name = c.create_unicode_buffer(128)
            class_name(hwnd, name, len(name))
            if name.value == "FLUTTER_RUNNER_WIN32_WINDOW":
                handle = hwnd
                return False
        return True

    app = subprocess.Popen([str(exe)], cwd=exe.parent)
    try:
        deadline = time.monotonic() + 60
        while handle is None:
            if app.poll() is not None:
                raise RuntimeError(f"App exited before first frame ({app.returncode})")
            if time.monotonic() >= deadline:
                raise TimeoutError("No visible Flutter window after 60 seconds")
            windows(visit, 0)
            if handle is None:
                time.sleep(0.2)

        widths = []
        for width in (390, 1250):
            if not move(handle, 10, 10, width, 700, True):
                raise c.WinError(c.get_last_error())
            if not ping(handle, 0, 0, 0, 2, 5000, None):
                raise TimeoutError(f"Windows app stopped responding at {width} pixels")
            bounds = w.RECT()
            if not rect(handle, c.byref(bounds)) or bounds.bottom <= 0:
                raise RuntimeError("Window has no usable client area")
            widths.append(bounds.right)
            check_frame(handle, bounds.right, bounds.bottom, output / f"client-{width}.bmp")
        if not 0 < widths[0] < widths[1]:
            raise RuntimeError(f"Window failed to resize, client widths {widths}")
        if not post(handle, 0x0010, 0, 0):  # WM_CLOSE
            raise c.WinError(c.get_last_error())
        if app.wait(timeout=15) != 0:
            raise RuntimeError(f"Windows app failed on exit ({app.returncode})")
        print(f"{exe.name} launched, resized to client widths {widths} and closed")
    finally:
        if app.poll() is None:
            app.kill()
            app.wait(timeout=10)


if __name__ == "__main__":
    build = Path(__file__).resolve().parents[1] / "native/build/windows"
    source = release_directory(build)
    # A copied bundle exposes accidental dependencies on adjacent build output.
    with tempfile.TemporaryDirectory(prefix="Arcane Windows release ") as project:
        bundle = shutil.copytree(source.parent, Path(project) / "Release")
        check_window(bundle / source.name, build.parent / "windows-frames")
