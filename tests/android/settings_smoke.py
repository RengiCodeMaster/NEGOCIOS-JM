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


def find(label, *, exact=False, scroll=False):
    seen = set()
    for _ in range(8):
        for node in hierarchy():
            labels = [node.get('content-desc', ''), node.get('text', '')]
            seen.update(part for part in labels if part)
            if exact:
                parts = [line.strip() for part in labels for line in part.splitlines()]
                matches = label in parts or any(
                    part.startswith(f'{label}, Tab ') or part.startswith(f'{label}, Pestaña ')
                    for part in parts
                )
            else:
                matches = any(label in part for part in labels)
            if matches:
                return node
        if scroll:
            shell('input', 'swipe', '650', '1320', '650', '520', '350')
        time.sleep(1)
    snapshot('error')
    raise AssertionError(f'Control ausente: {label}. Textos visibles: {sorted(seen)!r}')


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


def sqlite_snapshot():
    # Copiar también el WAL de la misma sesión en reposo, sin escribir en la app.
    path = 'app_flutter/negocios_jm.sqlite'
    root = Path(os.environ['RUNNER_TEMP']) / ('db-' + str(time.time_ns()))
    root.mkdir()
    for suffix in ['', '-wal']:
        if shell('run-as', APP, 'ls', path + suffix, '2>/dev/null', '||', 'true'):
            (root / ('db' + suffix)).write_bytes(adb('exec-out', 'run-as', APP, 'cat', path + suffix))
    return sqlite3.connect(f'file:{root}/db?mode=ro', uri=True)


def check_settings(expected):
    with sqlite_snapshot() as db:
        row = db.execute('SELECT business_name, currency_symbol, default_low_stock_threshold '
                         'FROM business_settings WHERE id=1').fetchone()
        assert row == expected, (row, expected)
        print('SQLite OK', row)


def check_catalog():
    tap(find('Stock', exact=True))
    tap(find('Producto', exact=True))
    find('Nuevo producto')
    tap(find('Nueva categoría', exact=True))
    tap(find('Guardar', exact=True))
    find('Escribe un nombre para la categoría.')
    edit(-1, 'Dulces')
    tap(find('Guardar', exact=True))
    for index, value in [(0, 'Chupete de fresa'), (1, '0.50'),
                         (2, '1.50'), (3, '20')]:
        # El buscador de la pantalla queda debajo de la hoja modal. Usamos
        # el final de la lista, que contiene los seis campos del producto.
        edit(index - 6, value)
    for index, invalid, message, valid in [
        (0, '', 'Escribe el nombre del producto.', 'Chupete de fresa'),
        (1, '-0.50', 'El costo no puede ser negativo.', '0.50'),
        (2, '0', 'El precio de venta debe ser mayor a 0.', '1.50'),
        (3, '-1', 'El stock no puede ser negativo.', '20'),
    ]:
        edit(index - 6, invalid)
        tap(find('Guardar producto', exact=True))
        find(message)
        with sqlite_snapshot() as db:
            for table in ['products', 'stock_movements']:
                assert db.execute('SELECT COUNT(*) FROM ' + table).fetchone() == (0,)
        edit(index - 6, valid)
    tap(find('Guardar producto', exact=True))
    margin = find('Ganas USD')
    margin_text = margin.get('text', '') + margin.get('content-desc', '')
    assert re.search(r'Ganas USD 1[.,]00\b', margin_text), margin_text
    snapshot('catalogo-alta')
    with sqlite_snapshot() as db:
        assert db.execute('SELECT name FROM categories').fetchall() == [('Dulces',)]
        assert db.execute('SELECT name, stock_quantity, is_active FROM products').fetchall() == [
            ('Chupete de fresa', 20, 1)
        ]
        assert db.execute('SELECT type, quantity_delta FROM stock_movements').fetchall() == [
            ('entrada', 20)
        ]

    shell('wm', 'size', '800x1800')
    find('Ganas USD')
    snapshot('catalogo-movil')
    shell('wm', 'size', '1800x1600')
    find('Ganas USD')
    tap(find('Categoría', exact=True))
    edit(-1, 'dulces')
    tap(find('Guardar', exact=True))
    find('Ya existe una categoría con ese nombre.')
    with sqlite_snapshot() as db:
        assert db.execute('SELECT name FROM categories').fetchall() == [('Dulces',)]
    tap(find('Cancelar', exact=True))

    tap(find('Dulces', exact=True))
    tap(find('Editar categoría', exact=True))
    edit(-1, 'Chupetes')
    tap(find('Guardar', exact=True))
    find('Chupetes', exact=True)
    tap(find('Más opciones', exact=True))
    tap(find('Archivar', exact=True))
    find('Archivar producto', exact=True)
    tap(find('Archivar', exact=True))
    find('Aún no tienes productos registrados.')
    with sqlite_snapshot() as db:
        assert db.execute('SELECT name FROM categories').fetchall() == [('Chupetes',)]
        assert db.execute('SELECT name, stock_quantity, is_active FROM products').fetchall() == [
            ('Chupete de fresa', 20, 0)
        ]
        assert db.execute('SELECT type, quantity_delta FROM stock_movements').fetchall() == [
            ('entrada', 20)
        ]
    print('Catálogo en Android OK. Alta, categoría, margen y archivo con historial.')


def launch():
    shell('am', 'force-stop', APP)
    shell('am', 'start', '-W', '-n', APP + '/.MainActivity')
    find('Ajustes del negocio')
    time.sleep(1)


def check_sales():
    # El caso anterior termina con el filtro de categoría activo.
    tap(find('Todos ('))
    tap(find('Producto', exact=True))
    find('Nuevo producto', exact=True)
    for index, value in [(0, 'Gelatina'), (1, '0.50'), (2, '2.00'), (3, '2')]:
        edit(index - 6, value)
    tap(find('Guardar producto', exact=True))
    find('Gelatina', exact=True)

    shell('wm', 'size', '800x1800')
    find('Vender', exact=True)
    find('Producto', exact=True)
    snapshot('stock-con-venta-movil')
    tap(find('Vender', exact=True))
    find('Nueva venta', exact=True)
    snapshot('ventas-movil')
    shell('wm', 'size', '1800x1600')
    tap(find('Confirmar venta', exact=True, scroll=True))
    find('Agrega al menos un producto')
    with sqlite_snapshot() as db:
        assert db.execute('SELECT COUNT(*) FROM sales').fetchone() == (0,)
    shell('input', 'swipe', '650', '520', '650', '1320', '350')
    tap(find('Agregar Gelatina', exact=True))
    snapshot('ventas-tablet')
    tap(find('Confirmar venta', exact=True, scroll=True))
    find('Vender', exact=True)
    with sqlite_snapshot() as db:
        assert db.execute('SELECT type, total_amount, paid_amount, debt_amount FROM sales').fetchall() == [
            ('contado', 2, 2, 0)
        ]
        assert db.execute("SELECT stock_quantity FROM products WHERE name='Gelatina'").fetchone() == (1,)

    # La confirmación anterior muestra un aviso y desplaza el botón mientras
    # termina la transición. Esperar antes de volver a abrir Nueva venta.
    time.sleep(5)
    tap(find('Vender', exact=True))
    find('Nueva venta', exact=True)
    for _ in range(5):
        tap(find('Agregar Gelatina', exact=True))
    tap(find('Fiado', exact=True))
    edit(0, 'Carlos')
    edit(1, '4.00')
    snapshot('ventas-fiado-tablet')
    tap(find('Registrar fiado', exact=True, scroll=True))
    find('Stock insuficiente', exact=True)
    snapshot('ventas-stock-insuficiente')
    tap(find('Cancelar', exact=True))
    with sqlite_snapshot() as db:
        assert db.execute('SELECT COUNT(*) FROM sales').fetchone() == (1,)
        assert db.execute('SELECT COUNT(*) FROM customers').fetchone() == (0,)
        assert db.execute("SELECT stock_quantity FROM products WHERE name='Gelatina'").fetchone() == (1,)
    tap(find('Registrar fiado', exact=True, scroll=True))
    tap(find('Confirmar igual', exact=True))
    find('Vender', exact=True)
    with sqlite_snapshot() as db:
        assert db.execute(
            'SELECT sales.type, total_amount, paid_amount, debt_amount, customers.name '
            'FROM sales JOIN customers ON customers.id=sales.customer_id'
        ).fetchall() == [('fiado', 10, 4, 6, 'Carlos')]
        assert db.execute("SELECT stock_quantity FROM products WHERE name='Gelatina'").fetchone() == (0,)
        assert db.execute('SELECT quantity FROM sale_items ORDER BY id').fetchall() == [(1,), (5,)]
    print('Ventas en Android OK. Contado, fiado y cancelación confirmados en SQLite.')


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
    check_catalog()
    check_sales()
