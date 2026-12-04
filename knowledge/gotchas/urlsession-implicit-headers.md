---
type: gotcha
title: URLSession adds headers the request never shows
description: Accept-Language comes from the Mac's languages; test privacy on the wire, not on URLRequest
---

# URLSession adds headers the request never shows

`URLRequest.allHTTPHeaderFields` lists only the headers the code set. Under it, CFNetwork adds more:

- `Accept-Language`, built from the Mac's preferred languages (for example `vi-VN, fr`), which tells the server about the user.
- `Accept-Encoding` and `Connection` (HTTP/1.1), or pseudo-headers (HTTP/2).
- A default `User-Agent` naming the app, CFNetwork and Darwin versions, unless one is set.

To send nothing about the user, set `User-Agent` and `Accept-Language` explicitly. A value set on the request replaces the system's; it is not sent alongside it. Use an ephemeral session, so no cookies, cache or credentials go out.

Test it on the wire. Point the real session at a loopback socket and compare the raw request against an allowlist. The update check's `LoopbackServer` in `macos/Tests/UpdateCheckTests.swift` does this. A test that reads the `URLRequest` passes while the leak ships.

A configured system proxy also sees the connection (a `CONNECT` to the host), with the system's own User-Agent.
