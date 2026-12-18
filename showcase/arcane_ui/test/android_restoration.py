"""Check process recreation on a disposable Android emulator with the showcase installed."""
import re
import subprocess
import sys
import time
import xml.etree.ElementTree as ET

PACKAGE = 'dev.arcane.arcane_native'


def adb(*args, check=True):
    return subprocess.run(
        ['adb', '-s', sys.argv[1], *args], check=check, timeout=20,
        capture_output=True, text=True,
    ).stdout.strip()


def launch():
    adb('shell', 'am', 'start', '-W', '-a', 'android.intent.action.MAIN',
        '-c', 'android.intent.category.LAUNCHER', '-f', '0x10200000',
        '-n', PACKAGE + '/.MainActivity')
    time.sleep(1)


def locate(label, package=PACKAGE):
    root = ET.Element('hierarchy')
    # A cold Flutter launch can return from 'am start -W' several seconds
    # before Android exposes the first semantics tree on a hosted emulator.
    deadline = time.monotonic() + 30
    waited = False
    while time.monotonic() < deadline:
        dump = adb('exec-out', 'uiautomator', 'dump', '/dev/tty')
        if '</hierarchy>' not in dump:
            time.sleep(1)
            continue
        root = ET.fromstring(dump.split('</hierarchy>')[0] + '</hierarchy>')
        labels = {node.get('content-desc'): node.get('bounds')
                  for node in root.iter('node') if node.get('package') == package}
        if label in labels:
            return map(int, re.findall(r'\d+', labels[label]))
        # The emulator can put a system-process ANR above a healthy app.
        # Wait once within the original deadline. Never dismiss an app error.
        system = [n for n in root.iter('node') if n.get('package') == 'android']
        if not waited and any(n.get('text', '').startswith(('System UI ', 'Process system '))
                              for n in system):
            wait = next((n for n in system if n.get('resource-id') == 'android:id/aerr_wait'
                         and n.get('enabled') == 'true'), None)
            if wait is not None:
                print('Waiting for the Android system process to respond.')
                tap(map(int, re.findall(r'\d+', wait.get('bounds'))))
                waited = True
        time.sleep(.5)
    visible = [n.get('text') or n.get('content-desc')
               for n in root.iter('node') if n.get('package') == package
               and (n.get('text') or n.get('content-desc'))]
    packages = sorted({n.get('package', '') for n in root.iter('node')})
    dialog = [(n.get('resource-id'), n.get('text') or n.get('content-desc'))
              for n in root.iter('node') if n.get('package') == 'android'
              and (n.get('text') or n.get('content-desc'))]
    raise RuntimeError(f'Missing {label!r} in {package}. Visible controls: {visible}. '
                       f'Packages in the accessibility tree: {packages}. '
                       f'Android controls: {dialog}')


def tap(bounds):
    x1, y1, x2, y2 = bounds
    adb('shell', 'input', 'tap', str((x1 + x2) // 2), str((y1 + y2) // 2))
    time.sleep(.4)


def press(label, package=PACKAGE):
    tap(locate(label, package))


def end_background_process(before):
    # Camera2 can expose its shutter while the caller still has foreground
    # priority. Android ignores am kill until that transition finishes.
    deadline = time.monotonic() + 20
    while time.monotonic() < deadline:
        if adb('shell', 'pidof', PACKAGE, check=False) != before:
            return
        adb('shell', 'am', 'kill', PACKAGE)
        time.sleep(.5)
    if adb('shell', 'pidof', PACKAGE, check=False) == before:
        raise RuntimeError(f'The original app process {before} is still alive')


def show_attachment():
    adb('shell', 'input', 'swipe', '540', '1820', '540', '470', '440')
    time.sleep(.8)


def interrupted_capture():
    # This flow targets the English AOSP Camera2 app.
    # Only the emulator's virtual scene should be used for this check.
    camera = 'com.android.camera2'
    show_attachment()
    before = adb('shell', 'pidof', PACKAGE)
    press('Take photo')
    locate('Shutter', camera)
    end_background_process(before)
    press('Shutter', camera)
    press('Done', camera)
    locate('Add session')
    after = adb('shell', 'pidof', PACKAGE)
    if before == after:
        raise RuntimeError('The picker returned to the original process')
    show_attachment()
    press('Save image')
    locate('Image saved')
    print(f'Recovered and saved the virtual camera image in process {after} after {before} exited.')


def main():
    if sys.argv[2:] not in ([], ['--camera']) or len(sys.argv) < 2 or not re.fullmatch('emulator-[0-9]+', sys.argv[1]):
        raise SystemExit('Pass one disposable emulator ID, e.g. emulator-5554 [--camera]')
    adb('shell', 'am', 'force-stop', PACKAGE)
    launch()
    press('Add session')
    locate('1 completed')
    press('Gallery')
    locate('Actions')
    before = adb('shell', 'pidof', PACKAGE)
    adb('shell', 'input', 'keyevent', 'KEYCODE_HOME')
    time.sleep(2)
    end_background_process(before)
    launch()
    after = adb('shell', 'pidof', PACKAGE)
    if before == after:
        raise RuntimeError('Expected a new process')
    locate('Actions')
    adb('shell', 'input', 'keyevent', 'KEYCODE_BACK')
    time.sleep(.5)
    locate('1 completed')
    print(f'Restored gallery, Back stack and session in process {after} after {before} exited.')
    if '--camera' in sys.argv:
        interrupted_capture()


if __name__ == '__main__':
    main()
