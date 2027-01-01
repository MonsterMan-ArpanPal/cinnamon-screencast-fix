#!/usr/bin/env python3
"""Direct test of org.cinnamon.Muffin.ScreenCast (no portal dialog)."""
import json
import os
import subprocess
import sys
import time

import gi
gi.require_version('Gio', '2.0')
from gi.repository import Gio, GLib

BUS_NAME = 'org.cinnamon.Muffin.ScreenCast'
ROOT_PATH = '/org/cinnamon/Muffin/ScreenCast'
IFACE = 'org.cinnamon.Muffin.ScreenCast'


def detect_connector():
    drm = '/sys/class/drm'
    try:
        names = sorted(os.listdir(drm))
    except OSError:
        names = []
    for name in names:
        path = os.path.join(drm, name)
        try:
            with open(os.path.join(path, 'status')) as f:
                status = f.read().strip()
        except OSError:
            continue
        if status == 'connected' and '-' in name:
            return name.split('-', 1)[1]
    return 'eDP-1'


CONNECTOR = sys.argv[1] if len(sys.argv) > 1 else detect_connector()
bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)


def call(dest, path, iface, method, params=None, timeout=15000):
    return bus.call_sync(dest, path, iface, method, params,
                         None, Gio.DBusCallFlags.NONE, timeout, None)


def prop(dest, path, iface, name):
    return call(dest, path, 'org.freedesktop.DBus.Properties', 'Get',
                GLib.Variant('(ss)', (iface, name))).unpack()[0]


def main():
    print('Connector:', CONNECTOR)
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
        result['node_id'] = params.unpack()[0]
        loop.quit()

    bus.signal_subscribe(BUS_NAME, IFACE + '.Stream', 'PipeWireStreamAdded',
                         stream_path, None, Gio.DBusSignalFlags.NONE, on_signal)

    print('Starting session...')
    call(BUS_NAME, session_path, IFACE + '.Session', 'Start')

    GLib.timeout_add_seconds(5, loop.quit)
    loop.run()

    ok = False
    try:
        if 'node_id' not in result:
            print('FAIL: no PipeWireStreamAdded signal')
        else:
            ok = True
            node_id = result['node_id']
            print('PipeWireStreamAdded node id:', node_id)
            params = prop(BUS_NAME, stream_path, IFACE + '.Stream', 'Parameters')
            print('Stream Parameters:', params)
            time.sleep(1)
            dump = subprocess.run(['pw-dump'], capture_output=True, text=True,
                                  timeout=10).stdout
            nodes = json.loads(dump)
            node = next((n for n in nodes if n.get('id') == node_id), None)
            in_graph = node is not None
            media_class = ''
            if node:
                media_class = node.get('info', {}).get('props', {}).get('media.class', '')
            video_class = media_class in ('Video/Source', 'Stream/Output/Video')
            print('Node in PipeWire graph:', 'yes' if in_graph else 'no')
            print('Node media class:', media_class or '(none)')
            print('Node is a video stream:', 'yes' if video_class else 'no')
            if not in_graph or not video_class:
                print('FAIL: PipeWire node check failed')
                ok = False
    finally:
        call(BUS_NAME, session_path, IFACE + '.Session', 'Stop')
        print('Session stopped.')

    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())
