#!/usr/bin/env python3
"""Forward IBus engine changes as flushed lines; an empty line means inactive."""

import sys

try:
    import gi

    gi.require_version("IBus", "1.0")
    from gi.repository import GLib, IBus
except (ImportError, ValueError):
    # Optional integration: keep the XKB label if bindings are unavailable.
    print("", flush=True)
    sys.exit(0)


class EngineWatcher:
    def __init__(self):
        self.revision = 0
        IBus.init()
        # libibus discovers the private bus and watches its address file for
        # startup/restarts, including the native Wayland IBus address.
        self.bus = IBus.Bus.new_async()
        self.bus.connect("connected", self.connected)
        self.bus.connect("disconnected", self.disconnected)
        self.bus.connect("global-engine-changed", self.engine_changed)
        self.bus.set_watch_ibus_signal(True)
        self.publish("")
        if self.bus.is_connected():
            self.connected(self.bus)

    def publish(self, name):
        print(name or "", flush=True)

    def connected(self, bus):
        self.revision += 1
        bus.get_global_engine_async(-1, None, self.initial_engine, self.revision)

    def initial_engine(self, bus, result, revision):
        try:
            engine = bus.get_global_engine_async_finish(result)
        except GLib.Error:
            engine = None
        # A signal or disconnect may have superseded this initial snapshot.
        if revision == self.revision and bus.is_connected():
            self.publish(engine.get_name() if engine else "")

    def engine_changed(self, bus, name):
        self.revision += 1
        self.publish(name)

    def disconnected(self, bus):
        self.revision += 1
        self.publish("")


if __name__ == "__main__":
    watcher = EngineWatcher()
    GLib.MainLoop().run()
