"""Give a lone tiled column the whole workspace and other columns half each."""

import json
import os
import socket
from collections import defaultdict


def connect():
    with socket.socket(socket.AF_UNIX) as sock:
        sock.connect(os.environ["NIRI_SOCKET"])
        return sock.makefile("rwb")


def request(stream, message):
    stream.write(json.dumps(message).encode() + b"\n")
    stream.flush()
    reply = json.loads(stream.readline())
    if "Err" in reply:
        raise RuntimeError(reply["Err"])


def tiled_columns(windows):
    workspaces = defaultdict(dict)
    for window in windows:
        workspace = window["workspace_id"]
        position = window["layout"]["pos_in_scrolling_layout"]
        if workspace is not None and position and not window["is_floating"]:
            # Stacked windows share a width, so target just one ID per column.
            workspaces[workspace].setdefault(position[0], window["id"])
    return workspaces


def resize(events, commands):
    windows = {}
    previous = {}
    for line in events:
        match json.loads(line):
            case {"WindowsChanged": {"windows": snapshot}}:
                windows = {w["id"]: w for w in snapshot}
            case {"WindowOpenedOrChanged": {"window": window}}:
                windows[window["id"]] = window
            case {"WindowClosed": {"id": window_id}}:
                windows.pop(window_id, None)
            case {"WindowLayoutsChanged": {"changes": changes}}:
                for window_id, layout in changes:
                    if window_id in windows:
                        windows[window_id]["layout"] = layout
            case _:
                continue

        current = tiled_columns(windows.values())
        for workspace, columns in current.items():
            # Ignore title updates, manual resizes and our own resize events.
            if previous.get(workspace) == columns:
                continue
            width = 100 if len(columns) == 1 else 50
            for window_id in columns.values():
                action = {"id": window_id, "change": {"SetProportion": width}}
                request(commands, {"Action": {"SetWindowWidth": action}})
        previous = current


if __name__ == "__main__":
    # An event stream stops accepting requests, so send actions separately.
    with connect() as events, connect() as commands:
        request(events, "EventStream")
        resize(events, commands)
