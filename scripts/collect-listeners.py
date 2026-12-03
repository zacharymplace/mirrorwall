#!/usr/bin/env python3
"""Collect listening TCP sockets, including those owned by other users.

Two views are merged, neither of which needs sudo:

- the user view (lsof), which describes the current user's own processes;
- the system view (netstat on macOS, ss on Linux), which lists every listening
  socket regardless of owner.

Without the system view, listeners owned by root or another account are missing,
so coverage is reported as incomplete.
"""
import json
import os
import re
import shutil
import subprocess
import sys

# Schedulers often run with a PATH that lacks the sbin directories where lsof and
# netstat live, which would otherwise produce an empty scan.
FALLBACK_PATH = "/usr/sbin:/sbin:/usr/bin:/bin"


def find_tool(name):
    fallback = os.environ.get("MIRRORWALL_SYSTEM_PATH", FALLBACK_PATH)
    return shutil.which(name, path=os.pathsep.join([os.environ.get("PATH", ""), fallback]))


def run(name, *args):
    """Return the tool's output lines, or None if it is missing or produced nothing usable."""
    tool = find_tool(name)
    if not tool:
        return None
    try:
        done = subprocess.run([tool, *args], capture_output=True, text=True, timeout=60)
    except (OSError, subprocess.SubprocessError):
        return None
    # lsof exits 1 when some filesystem cannot be inspected but still lists sockets.
    if done.returncode != 0 and not done.stdout.strip():
        return None
    return done.stdout.splitlines()


def normalize_address(address):
    address = address.strip("[]")
    return "*" if address in {"*", "0.0.0.0", "::"} else address


def classify_bind(address):
    if address == "*":
        return "wildcard"
    bare = address.replace("[", "").replace("]", "")
    if bare.startswith("127.") or bare.startswith("::ffff:127.") or bare in {"::1", "localhost"}:
        return "loopback"
    if bare.startswith("fe80::1%lo"):
        return "loopback"
    return "specific"


def listener(process, pid, address, port, raw, source):
    address = normalize_address(address)
    return {
        "process": process,
        "pid": pid,
        "address": address,
        "port": port,
        "bind": classify_bind(address),
        "raw": raw,
        "source": source,
    }


def user_view():
    lines = run("lsof", "-nP", "-iTCP", "-sTCP:LISTEN")
    if lines is None:
        return None
    found = []
    for raw in lines:
        parts = raw.split()
        match = re.search(r"\sTCP\s+(\S+):(\d+)\s+\(LISTEN\)", raw)
        if not match or len(parts) < 2:
            continue
        found.append(listener(parts[0], parts[1], match.group(1), int(match.group(2)), raw, "lsof"))
    return found


def process_name(pid):
    lines = run("ps", "-p", pid, "-o", "comm=")
    if not lines or not lines[0].strip():
        return "unknown"
    return os.path.basename(lines[0].strip())


def parse_netstat(lines):
    columns = []
    found = []
    for raw in lines:
        if raw.startswith("Proto"):
            # Columns after "(state)" differ between macOS releases.
            columns = raw.split("(state)", 1)[-1].split()
            continue
        parts = raw.split()
        if len(parts) < 6 or not parts[0].startswith("tcp") or parts[5] != "LISTEN":
            continue
        address, _, port = parts[3].rpartition(".")
        if not port.isdigit():
            continue
        process, pid = "unknown", "unknown"
        extras = parts[6:]
        if "process:pid" in columns:
            # Process names may contain spaces, so match the remainder of the line.
            skip = columns.index("process:pid")
            rest = " ".join(extras[skip:])
            match = re.match(r"(.+?):(\d+)(?:\s|$)", rest)
            if match:
                process, pid = match.group(1), match.group(2)
        elif "pid" in columns:
            index = columns.index("pid")
            if index < len(extras) and extras[index].isdigit() and extras[index] != "0":
                pid = extras[index]
                process = process_name(pid)
        found.append(listener(process, pid, address, int(port), raw, "netstat"))
    return found


def parse_ss(lines):
    found = []
    for raw in lines:
        parts = raw.split()
        if len(parts) < 5 or parts[0] != "LISTEN":
            continue
        address, _, port = parts[3].rpartition(":")
        if not port.isdigit():
            continue
        match = re.search(r'\(\("([^"]+)",pid=(\d+)', raw)
        process, pid = (match.group(1), match.group(2)) if match else ("unknown", "unknown")
        found.append(listener(process, pid, address, int(port), raw, "ss"))
    return found


def system_view():
    system = run("uname", "-s")
    if system and system[0].strip() == "Darwin":
        # bin/mirrorwall passes its listing down; see the note there. -l keeps long IPv6
        # addresses from being truncated.
        snapshot = os.environ.get("MIRRORWALL_NETSTAT")
        lines = snapshot.splitlines() if snapshot else run("netstat", "-anvl", "-p", "tcp")
        # An empty listing means netstat was blanked (see bin/mirrorwall), not that nothing listens.
        if lines is None or not any(line.startswith("Proto") for line in lines):
            return "netstat", None
        return "netstat", parse_netstat(lines)
    lines = run("ss", "-H", "-ltnp")
    return "ss", None if lines is None else parse_ss(lines)


def collect():
    own = user_view()
    system_name, everyone = system_view()
    listeners = list(own or [])

    own_processes = {(item["pid"], item["port"]) for item in listeners}
    own_sockets = {(item["address"], item["port"]) for item in listeners}
    for item in everyone or []:
        if (item["pid"], item["port"]) in own_processes:
            continue
        if item["pid"] == "unknown" and (item["address"], item["port"]) in own_sockets:
            continue
        listeners.append(item)

    sources = []
    if own is not None:
        sources.append("lsof")
    if everyone is not None:
        sources.append(system_name)

    warnings = []
    if everyone is None:
        warnings.append(f"{system_name} unavailable: listeners owned by other users are not visible")
    if own is None and everyone is None:
        warnings.append("no listener source worked: this scan saw nothing")

    return {
        "coverage": {"complete": everyone is not None, "sources": sources, "warnings": warnings},
        "listeners": listeners,
    }


if __name__ == "__main__":
    result = collect()
    if "--text" in sys.argv[1:]:
        for warning in result["coverage"]["warnings"]:
            print(f"WARNING: {warning}")
        for item in result["listeners"]:
            print(item["raw"])
    else:
        print(json.dumps(result, indent=2))
