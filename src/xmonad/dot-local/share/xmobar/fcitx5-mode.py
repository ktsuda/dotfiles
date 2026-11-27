#!/usr/bin/env python3
# Show the fcitx5 input mode (en / A_ / あ / ア ...) in xmobar.
#
# fcitx5 exposes no sub-mode (SKK input mode) over its controller API, but its
# notificationitem module publishes the status-area actions in a DBusMenu once a
# StatusNotifierWatcher exists. So the daemon acts as a minimal watcher, lets
# fcitx5 register, and re-reads the menu whenever it signals a change.
#
# Usage:
#   fcitx5-mode.py           daemon; run once per session (xmonad startupHook)
#   fcitx5-mode.py --follow  print the mode on every change (xmobar CommandReader)
# Split in two because one xmobar runs per screen, but only one process can own
# the watcher name.
import os
import sys

import dbus
import dbus.mainloop.glib
import dbus.service
from gi.repository import GLib

WATCHER = "org.kde.StatusNotifierWatcher"
MENU = "com.canonical.dbusmenu"
IFACE = "io.github.ktsuda.Fcitx5Mode"
PATH = "/StatusNotifierWatcher"
ON = "<fc=#f38ba8> {} </fc>"
OFF = "<fc=#6c7086> {} </fc>"
UNKNOWN = OFF.format("--")
# Pad full-width labels to the width of "en" / "A_" (32px with ON's spaces).
# Spaces next to a CJK glyph render at 4px, not 8px, hence two per side.
RELABEL = {"あ": " あ ", "ア": " ア ", "Ａ": " Ａ "}

dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
bus = dbus.SessionBus()


def mode(service):
    menu = bus.get_object(service, "/MenuBar")
    menu.AboutToShow(0, dbus_interface=MENU)
    _, (_, _, items) = menu.GetLayout(0, -1, [], dbus_interface=MENU)
    current_im = None
    for _, props, children in items:
        label = str(props.get("label", ""))
        # The engine's mode action is a submenu labelled "<mode> - <description>".
        if children and props.get("children-display") == "submenu":
            short = label.split(" - ")[0]
            return ON.format(RELABEL.get(short, short))
        if props.get("toggle-type") == "radio" and props.get("toggle-state") == 1:
            current_im = props
    if current_im is None or current_im.get("icon-name") == "input-keyboard":
        return OFF.format("en")
    return ON.format(current_im.get("label", "?"))


class Watcher(dbus.service.Object):
    current = UNKNOWN

    def refresh(self, service):
        try:
            text = mode(service)
        except dbus.DBusException:
            text = UNKNOWN
        if text != self.current:
            self.current = text
            self.Changed(text)
        return False

    @dbus.service.signal(IFACE, signature="s")
    def Changed(self, text):
        pass

    @dbus.service.method(IFACE, out_signature="s")
    def Current(self):
        return self.current

    @dbus.service.method(WATCHER, in_signature="s", sender_keyword="sender")
    def RegisterStatusNotifierItem(self, _, sender=None):
        # fcitx5 exports the menu right after registering; give it a moment.
        GLib.timeout_add(300, self.refresh, sender)

    @dbus.service.method(WATCHER, in_signature="s")
    def RegisterStatusNotifierHost(self, _):
        pass

    @dbus.service.method(dbus.PROPERTIES_IFACE, in_signature="ss", out_signature="v")
    def Get(self, _, prop):
        return self.GetAll(WATCHER)[prop]

    @dbus.service.method(dbus.PROPERTIES_IFACE, in_signature="s", out_signature="a{sv}")
    def GetAll(self, _):
        return {
            "IsStatusNotifierHostRegistered": True,
            "ProtocolVersion": 0,
            "RegisteredStatusNotifierItems": dbus.Array([], "s"),
        }


def daemon():
    if bus.name_has_owner(WATCHER):
        sys.exit(f"{WATCHER} is already owned")
    watcher = Watcher(dbus.service.BusName(WATCHER, bus, do_not_queue=True), PATH)
    # NewIcon covers IM switches; SKK sub-mode changes only rebuild the menu
    # (LayoutUpdated). AboutToShow in mode() does not emit LayoutUpdated.
    for member, iface, path in (
        ("NewIcon", "org.kde.StatusNotifierItem", "/StatusNotifierItem"),
        ("LayoutUpdated", MENU, "/MenuBar"),
    ):
        bus.add_signal_receiver(
            lambda *_, sender=None: watcher.refresh(sender),
            member,
            iface,
            path=path,
            sender_keyword="sender",
        )


def follow():
    def show(text):
        try:
            print(text, flush=True)
        except BrokenPipeError:
            os._exit(0)

    # os._exit: GLib and dbus-python callbacks swallow SystemExit.
    # Exit as soon as xmobar goes away. Writes happen only on mode changes, so
    # waiting for EPIPE would leave one orphan per xmobar restart or crash.
    GLib.io_add_watch(sys.stdout.fileno(), GLib.IO_ERR | GLib.IO_HUP, lambda *_: os._exit(0))

    def pull(*_):
        try:
            show(bus.get_object(WATCHER, PATH).Current(dbus_interface=IFACE))
        except dbus.DBusException:
            show(UNKNOWN)

    # Survives daemon restarts: the match follows whoever owns the name.
    bus.add_signal_receiver(show, "Changed", IFACE, bus_name=WATCHER, path=PATH)
    bus.watch_name_owner(WATCHER, pull)


if __name__ == "__main__":
    follow() if sys.argv[1:] == ["--follow"] else daemon()
    GLib.MainLoop().run()
