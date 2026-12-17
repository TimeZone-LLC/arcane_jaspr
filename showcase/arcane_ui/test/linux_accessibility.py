"""Exercise a Linux release via AT-SPI and an isolated X11 keyboard.

Debian packages: at-spi2-core python3-pyatspi dbus-x11 xvfb xauth xdotool
Run python3 test/linux_accessibility.py native/build/linux/arm64/release/bundle/arcane_native
from showcase/arcane_ui, substituting the architecture of the release.
"""
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time


def descendants(node):
    yield node
    for child in node:
        if child is not None:
            yield from descendants(child)


def verify(process):
    import pyatspi as at
    from gi.repository import GLib

    desktop = at.Registry.getDesktop(0)

    def wait(description, probe):
        deadline = time.monotonic() + 15
        while time.monotonic() < deadline:
            if process.poll() is not None:
                raise RuntimeError(f'Showcase exited with {process.returncode}')
            try:
                result = probe()
                if result:
                    return result
            except GLib.Error:
                # The previous tree can disappear as Flutter changes routes.
                pass
            time.sleep(.05)
        raise RuntimeError(f'Timed out waiting for {description}')

    app = wait('AT-SPI application', lambda: next(
        (n for n in desktop if n and n.get_process_id() == process.pid), None))

    def find(label, role=None, state=None):
        return wait(label, lambda: next((
            n for n in descendants(app)
            if (n.name or '').split('\n')[0] == label
            and (role is None or n.getRole() == role)
            and (state is None or n.getState().contains(state))
        ), None))

    def key(symbol, focus=None, role=at.ROLE_PUSH_BUTTON):
        subprocess.run(['xdotool', 'key', symbol], check=True, timeout=5)
        if focus:
            return find(focus, role, at.STATE_FOCUSED)

    find('Arcane UI', at.ROLE_HEADING)
    find('Project name', at.ROLE_TEXT, at.STATE_FOCUSABLE)
    find('0 completed')
    windows = subprocess.check_output(
        ['xdotool', 'search', '--sync', '--onlyvisible', '--pid', str(process.pid)],
        text=True, timeout=5).splitlines()
    subprocess.run(['xdotool', 'windowfocus', '--sync', windows[-1]],
                   check=True, timeout=5)
    key('Tab', 'Dashboard')
    key('Tab', 'Gallery')
    key('shift+Tab', 'Dashboard')
    for label in ['Gallery', 'Ascii', 'Theme', 'Dark mode', 'High contrast']:
        key('Tab', label)
    key('Tab', 'Project name', at.ROLE_TEXT)
    add = key('Tab', 'Add session')
    key('Return')
    find('1 completed')

    # Invoke the exposed action by name, independently of keyboard activation.
    actions = add.queryAction()
    tap = next((i for i in range(actions.nActions) if actions.getName(i) == 'Tap'), None)
    if tap is None or not actions.doAction(tap):
        raise RuntimeError('AT-SPI could not activate Add session')
    find('2 completed')
    for label in ['Choose image', 'Save project', 'Reset sessions']:
        key('Tab', label)
    key('Return', 'Cancel')
    find('Reset sessions?', at.ROLE_HEADING)
    labels = {n.name for n in descendants(app) if n.getRole() not in
              (at.ROLE_APPLICATION, at.ROLE_FRAME) and n.name}
    if labels != {'Reset sessions?', 'This clears your session count.',
                  'Cancel', 'Reset count'}:
        raise RuntimeError(f'Unexpected labels in the modal tree: {labels}')
    key('Tab', 'Reset count')
    key('Tab', 'Cancel')
    key('shift+Tab', 'Reset count')
    key('Escape', 'Reset sessions')
    find('2 completed')
    box = key('Tab', 'Design', at.ROLE_CHECK_BOX)
    if box.getState().contains(at.STATE_CHECKED):
        raise RuntimeError('Design should start unchecked in a fresh profile')
    key('space')
    find('Design', at.ROLE_CHECK_BOX, at.STATE_CHECKED)
    print('AT-SPI passed keyboard traversal, button actions, dialog isolation, '
          'focus restoration and checkbox state.')


def main():
    if len(sys.argv) == 2:
        # Keep keyboard input, app storage and accessibility events isolated.
        os.execvp('xvfb-run', ['xvfb-run', '-a', '-s', '-screen 0 1280x720x24',
                               'dbus-run-session', '--', sys.executable, __file__,
                               '--isolated', str(Path(sys.argv[1]).resolve())])
    if len(sys.argv) != 3 or sys.argv[1] != '--isolated':
        raise SystemExit('Pass the path to the Linux showcase executable')
    with tempfile.TemporaryDirectory() as home:
        env = dict(os.environ, HOME=home, XDG_CONFIG_HOME=home + '/config',
                   XDG_DATA_HOME=home + '/data', GTK_MODULES='atk-bridge',
                   NO_AT_BRIDGE='0', GDK_BACKEND='x11', LC_ALL='C.UTF-8')
        with subprocess.Popen([sys.argv[2]], env=env) as process:
            try:
                verify(process)
            finally:
                process.terminate()
                try:
                    process.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    process.kill()


if __name__ == '__main__':
    main()
