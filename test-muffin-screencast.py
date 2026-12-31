#!/usr/bin/env python3
"""Direct test of org.cinnamon.Muffin.ScreenCast (no portal dialog)."""
import subprocess, sys, time
import gi
gi.require_version('Gio', '2.0')
from gi.repository import Gio, GLib

BUS_NAME = 'org.cinnamon.Muffin.ScreenCast'
ROOT_PATH = '/org/cinnamon/Muffin/ScreenCast'
IFACE = 'org.cinnamon.Muffin.ScreenCast'
CONNECTOR = sys.argv[1] if len(sys.argv) > 1 else 'eDP-1'

bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)


def call(dest, path, iface, method, params=None, timeout=15000):
    return bus.call_sync(dest, path, iface, method, params,
                         None, Gio.DBusCallFlags.NONE, timeout, None)


def prop(dest, path, iface, name):
    return call(dest, path, 'org.freedesktop.DBus.Properties', 'Get',
                GLib.Variant('(ss)', (iface, name))).unpack()[0]


print('Muffin ScreenCast Version:', prop(BUS_NAME, ROOT_PATH, IFACE, 'Version'))

session_path = call(BUS_NAME, ROOT_PATH, IFACE, 'CreateSession',
                    GLib.Variant('(a{sv})', ({},))).unpack()[0]
print('Session path:', session_path)

stream_path = call(BUS_NAME, session_path, IFACE + '.Session', 'RecordMonitor',
                   GLib.Variant('(sa{sv})',
                                (CONNECTOR, {'cursor-mode': GLib.Variant('u', 2)}))
                   ).unpack()[0]
print('Stream path:', stream_path)

loop = GLib.MainLoop()
result = {}


def on_signal(conn, sender, path, iface, signal, params):
    node_id = params.unpack()[0]
    result['node_id'] = node_id
    loop.quit()


bus.signal_subscribe(BUS_NAME, IFACE + '.Stream', 'PipeWireStreamAdded',
                     stream_path, None, Gio.DBusSignalFlags.NONE, on_signal)

print('Starting session...')
call(BUS_NAME, session_path, IFACE + '.Session', 'Start')

GLib.timeout_add_seconds(5, loop.quit)
loop.run()

if 'node_id' not in result:
    print('FAIL: no PipeWireStreamAdded signal')
else:
    node_id = result['node_id']
    print('PipeWireStreamAdded node id:', node_id)
    params = prop(BUS_NAME, stream_path, IFACE + '.Stream', 'Parameters')
    print('Stream Parameters:', params)
    time.sleep(1)
    dump = subprocess.run(['pw-dump'], capture_output=True, text=True, timeout=10).stdout
    marker = '"object.id": %d' % node_id
    print('Node in PipeWire graph:', 'yes' if marker in dump else 'no')
    print('Node media class present:', 'Video/Source' in dump)

call(BUS_NAME, session_path, IFACE + '.Session', 'Stop')
print('Session stopped.')
