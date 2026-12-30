"""Prueba de ajustes en un emulador efímero de Actions con datos ficticios."""
import os
import re
import sqlite3
import subprocess
import time
import xml.etree.ElementTree as ET
from pathlib import Path

APP = 'com.jmsolutions.negocios_jm'
OUT = Path('evidence')


def adb(*args):
    return subprocess.check_output(['adb', '-e', *args], timeout=45)


def shell(*args):
    return adb('shell', *args).decode().strip()


def snapshot(name):
    (OUT / f'{name}.png').write_bytes(adb('exec-out', 'screencap', '-p'))


def hierarchy():
    for _ in range(3):
        result = shell('uiautomator', 'dump', '/sdcard/jm.xml')
        if 'dumped' in result.lower():
            return list(ET.fromstring(adb('exec-out', 'cat', '/sdcard/jm.xml')).iter('node'))
        time.sleep(1)
    raise AssertionError('Android no entregó la jerarquía de la pantalla')


def find(label):
    for _ in range(8):
        for node in hierarchy():
            if label in (node.get('content-desc', '') + node.get('text', '')):
                return node
        time.sleep(1)
    snapshot('error')
    raise AssertionError(f'Control ausente: {label}')


def tap(node):
    left, top, right, bottom = map(int, re.findall(r'\d+', node.get('bounds')))
    shell('input', 'tap', str((left + right) // 2), str((top + bottom) // 2))


def edit(index, text):
    fields = [n for n in hierarchy() if n.get('class') == 'android.widget.EditText']
    tap(fields[index])
    time.sleep(0.6)
    shell('input', 'keyevent', 'KEYCODE_MOVE_END')
    shell('input', 'keyevent', *(['KEYCODE_DEL'] * 16))
    if text:
        shell('input', 'text', "'" + text.replace(' ', '%s') + "'")
    if 'mInputShown=true' in shell('dumpsys', 'input_method'):
        shell('input', 'keyevent', 'KEYCODE_BACK')
    time.sleep(0.6)


def check_settings(expected):
    # Copiar también el WAL de la misma sesión en reposo, sin escribir en la app.
    path = 'app_flutter/negocios_jm.sqlite'
    root = Path(os.environ['RUNNER_TEMP']) / ('db-' + str(time.time_ns()))
    root.mkdir()
    for suffix in ['', '-wal']:
        if shell('run-as', APP, 'ls', path + suffix, '2>/dev/null', '||', 'true'):
            (root / ('db' + suffix)).write_bytes(adb('exec-out', 'run-as', APP, 'cat', path + suffix))
    with sqlite3.connect(f'file:{root}/db?mode=ro', uri=True) as db:
        row = db.execute('SELECT business_name, currency_symbol, default_low_stock_threshold '
                         'FROM business_settings WHERE id=1').fetchone()
        assert row == expected, (row, expected)
        print('SQLite OK', row)


def launch():
    shell('am', 'force-stop', APP)
    shell('am', 'start', '-W', '-n', APP + '/.MainActivity')
    find('Ajustes del negocio')
    time.sleep(1)


if __name__ == '__main__':
    if os.environ.get('GITHUB_ACTIONS') != 'true' or shell('getprop', 'ro.kernel.qemu') != '1':
        raise SystemExit('Se requiere un emulador de CI')
    OUT.mkdir(exist_ok=True)
    adb('install', 'app-debug.apk')
    shell('settings', 'put', 'secure', 'show_ime_with_hard_keyboard', '0')
    shell('wm', 'density', '320')
    shell('wm', 'size', '800x1800')
    shell('svc', 'wifi', 'disable')
    shell('svc', 'data', 'disable')
    launch()
    find('Mi Negocio')
    snapshot('inicio-movil')
    initial = ('Mi Negocio', 'S/', 5)
    check_settings(initial)
    tap(find('Ajustes del negocio'))
    find('Guardar cambios')
    find('Avisa con esta cantidad o menos.')
    snapshot('ajustes')
    for field, bad, error, good in [
        (0, '', 'Escribe el nombre', 'Chupetes Maria'),
        (1, '', 'Indica el símbolo', 'USD'),
        (2, '-1', '0 o mayor', '4'),
    ]:
        edit(field, bad)
        tap(find('Guardar cambios'))
        find(error)
        check_settings(initial)
        edit(field, good)
    tap(find('Guardar cambios'))
    time.sleep(1)
    check_settings(('Chupetes Maria', 'USD', 4))
    launch()
    find('Chupetes Maria')
    find('USD')
    snapshot('reinicio')
    shell('wm', 'size', '1800x1600')
    time.sleep(2)
    find('Chupetes Maria')
    snapshot('inicio-tablet')
    print('Persistencia tras reinicio en Android OK')
