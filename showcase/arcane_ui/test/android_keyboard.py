"""Check modal traversal with the system keyboard on the disposable Android emulator."""
import re
import sys
import time
import xml.etree.ElementTree as ET

from android_restoration import PACKAGE, adb, launch, press


def controls():
    # Request a fresh Android accessibility tree, independent of Flutter finders.
    for _ in range(3):
        dump = adb('exec-out', 'uiautomator', 'dump', '/dev/tty')
        if '</hierarchy>' in dump:
            root = ET.fromstring(dump.split('</hierarchy>')[0] + '</hierarchy>')
            return [n for n in root.iter('node') if n.get('package') == PACKAGE]
        time.sleep(1)
    raise RuntimeError('Could not read the Android accessibility tree')


def bounds(node):
    return tuple(map(int, re.findall(r'-?\d+', node.get('bounds'))))


def open_commands():
    press('Gallery')
    for _ in range(6):
        for node in controls():
            if node.get('content-desc') == 'Find a command':
                x1, y1, x2, y2 = bounds(node)
                if y2 - y1 > 54:
                    adb('shell', 'input', 'tap', str((x1+x2)//2), str((y1+y2)//2))
                    return
        adb('shell', 'input', 'swipe', '520', '1880', '520', '510', '535')
        time.sleep(1)
    raise RuntimeError('Command button missing from Gallery')


def keyboard(visible):
    for _ in range(20):
        display = adb('shell', 'dumpsys', 'window', 'displays')
        match = re.search(
            r'type=ime frame=\[\d+,(\d+)\]\[\d+,\d+\].*? visible=(true|false)',
            display,
        )
        if match and (match[2] == 'true') == visible:
            if not visible or int(match[1]) > 0:
                return int(match[1])
        time.sleep(.5)
    raise RuntimeError('Expected the software keyboard to be ' +
                       ('visible' if visible else 'hidden'))


def verify_dialog(limit):
    nodes = controls()
    buttons = {n.get('content-desc'): n for n in nodes
               if n.get('class') == 'android.widget.Button'}
    if 'Find a command' in buttons or 'Open menu' in buttons:
        raise RuntimeError('The modal exposed the underlying page')
    fields = [n for n in nodes if n.get('class') == 'android.widget.EditText']
    if len(fields) != 1 or fields[0].get('text') != 'summary':
        drafts = [field.get('text') for field in fields]
        raise RuntimeError(f'Expected a single search draft of summary, found {drafts}')
    if fields[0].get('hint') != 'Search commands':
        raise RuntimeError(f"Unexpected search label {fields[0].get('hint')!r}")
    previous_bottom = 0
    for label, node in [('Search commands', fields[0]),
                        ('View project details', buttons.get('View project details')),
                        ('Close', buttons.get('Close'))]:
        if node is None:
            raise RuntimeError('Missing accessible control ' + label)
        left, top, right, bottom = bounds(node)
        if not (0 <= left < right <= 1080 and 0 <= top < bottom <= limit):
            raise RuntimeError(f'{label} outside visible area {bounds(node)}')
        if top < previous_bottom:
            raise RuntimeError(f'{label} overlaps the preceding control')
        previous_bottom = bottom
        print(f'{label} at {bounds(node)}, visible bottom {limit}')


def main():
    if len(sys.argv) != 2 or not re.fullmatch('emulator-[0-9]+', sys.argv[1]):
        raise SystemExit('Pass one disposable emulator ID, e.g. emulator-5554')
    adb('shell', 'am', 'force-stop', PACKAGE)
    launch()
    open_commands()
    keyboard(True)
    # A delayed update from the previous frame can overwrite newer edits.
    # Repeat on the same controller and check every draft, including the first.
    for trial in range(6):
        if trial:
            adb('shell', 'input', 'keyevent', *(['KEYCODE_DEL'] * len('summary')))
            time.sleep(.8)
        adb('shell', 'input', 'text', 'summary')
        time.sleep(.8)
        print(f'Typing trial {trial + 1}')
        verify_dialog(keyboard(True))
    adb('shell', 'input', 'keyevent', 'KEYCODE_BACK')
    keyboard(False)
    time.sleep(.6)
    verify_dialog(2400)
    close = next(n for n in controls()
                 if n.get('class') == 'android.widget.Button'
                 and n.get('content-desc') == 'Close')
    x1, y1, x2, y2 = bounds(close)
    adb('shell', 'input', 'tap', str((x1+x2)//2), str((y1+y2)//2))
    time.sleep(.6)
    if not any(n.get('content-desc') == 'Find a command' for n in controls()):
        raise RuntimeError('The page did not return after dismissal')
    print('Verified command accessibility and draft retention across keyboard dismissal.')


if __name__ == '__main__':
    main()
