"""A pretend music player on the test's own private bus."""
import sys
from gi.repository import Gio, GLib

XML = """<node><interface name="org.mpris.MediaPlayer2"><property name="Identity" type="s" access="read"/>
<property name="CanQuit" type="b" access="read"/><property name="CanRaise" type="b" access="read"/>
<property name="HasTrackList" type="b" access="read"/><property name="SupportedUriSchemes" type="as" access="read"/>
<property name="SupportedMimeTypes" type="as" access="read"/></interface>
<interface name="org.mpris.MediaPlayer2.Player"><property name="PlaybackStatus" type="s" access="read"/>
<property name="Metadata" type="a{sv}" access="read"/><property name="CanPlay" type="b" access="read"/>
<property name="CanPause" type="b" access="read"/><property name="CanControl" type="b" access="read"/>
<property name="CanSeek" type="b" access="read"/><property name="CanGoNext" type="b" access="read"/>
<property name="CanGoPrevious" type="b" access="read"/><property name="Position" type="x" access="read"/>
<property name="Rate" type="d" access="read"/><property name="MinimumRate" type="d" access="read"/>
<property name="MaximumRate" type="d" access="read"/><property name="Volume" type="d" access="read"/></interface></node>"""
title, artist, art = sys.argv[1:4]
meta = {"mpris:trackid": GLib.Variant("o", "/track/1"), "xesam:title": GLib.Variant("s", title),
        "xesam:artist": GLib.Variant("as", [artist]), "mpris:artUrl": GLib.Variant("s", art)}
values = {"Identity": ("s", "Test"), "PlaybackStatus": ("s", "Playing"), "Metadata": ("a{sv}", meta), "Position": ("x", 0),
          "SupportedUriSchemes": ("as", []), "SupportedMimeTypes": ("as", [])}


def get(_c, _s, _p, _i, name):
    if name in values:
        return GLib.Variant(*values[name])
    return GLib.Variant("d", 1.0) if name in ("Rate", "MinimumRate", "MaximumRate", "Volume") else GLib.Variant("b", name in ("CanControl", "CanPlay"))


bus = Gio.bus_get_sync(Gio.BusType.SESSION)
for interface in Gio.DBusNodeInfo.new_for_xml(XML).interfaces:
    bus.register_object("/org/mpris/MediaPlayer2", interface, None, get, None)
Gio.bus_own_name_on_connection(bus, "org.mpris.MediaPlayer2.test", 0, None, None)
GLib.MainLoop().run()
