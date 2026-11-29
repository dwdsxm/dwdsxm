#!/usr/bin/env python3
"""rcon.py - minimal Minecraft RCON client (no external deps).

Usage:
  python3 rcon.py <host> <port> <password> <command> [more commands...]
Example:
  python3 rcon.py 127.0.0.1 25575 secret "say hi" "stop"
"""
import socket
import struct
import sys


def pack(req_id: int, req_type: int, body: str) -> bytes:
    data = body.encode("utf-8")
    payload = struct.pack("<ii", req_id, req_type) + data + b"\x00\x00"
    return struct.pack("<i", len(payload)) + payload


def recv_packet(sock: socket.socket) -> bytes:
    raw = sock.recv(4)
    if len(raw) < 4:
        return b""
    (length,) = struct.unpack("<i", raw)
    buf = b""
    while len(buf) < length:
        chunk = sock.recv(length - len(buf))
        if not chunk:
            break
        buf += chunk
    return buf[8:-2]


def main() -> int:
    if len(sys.argv) < 5:
        print(__doc__)
        return 1
    host, port, password = sys.argv[1], int(sys.argv[2]), sys.argv[3]
    commands = sys.argv[4:]
    sock = socket.create_connection((host, port), timeout=8)
    sock.sendall(pack(1, 3, password))
    recv_packet(sock)
    for i, cmd in enumerate(commands, start=2):
        sock.sendall(pack(i, 2, cmd))
        print(recv_packet(sock).decode("utf-8", "replace"))
    sock.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())