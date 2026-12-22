import Foundation

/// Serves one HTTP reply with `body` on 127.0.0.1 and keeps the raw request it received.
final class LoopbackServer {
    let url: URL
    private let lock = NSLock()
    private var received = ""

    var request: String {
        lock.lock()
        defer { lock.unlock() }
        return received
    }

    init?(path: String, body: Data, type: String, status: String = "200 OK", headers: [String: String] = [:]) {
        let fd = Darwin.socket(AF_INET, SOCK_STREAM, 0)
        guard fd >= 0 else {
            return nil
        }
        var address = sockaddr_in()
        address.sin_family = sa_family_t(AF_INET)
        address.sin_addr.s_addr = inet_addr("127.0.0.1")
        address.sin_port = 0
        var length = socklen_t(MemoryLayout<sockaddr_in>.size)
        let bound = withUnsafeMutablePointer(to: &address) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                bind(fd, $0, length) == 0 && listen(fd, 1) == 0 && getsockname(fd, $0, &length) == 0
            }
        }
        guard bound else {
            close(fd)
            return nil
        }
        url = URL(string: "http://127.0.0.1:\(UInt16(bigEndian: address.sin_port))\(path)")!
        Thread.detachNewThread { [self] in
            let client = accept(fd, nil, nil)
            guard client >= 0 else {
                return
            }
            var bytes: [UInt8] = []
            var buffer = [UInt8](repeating: 0, count: 4096)
            while !String(decoding: bytes, as: UTF8.self).contains("\r\n\r\n") {
                let count = read(client, &buffer, buffer.count)
                if count <= 0 {
                    break
                }
                bytes += buffer[0..<count]
            }
            lock.lock()
            received = String(decoding: bytes, as: UTF8.self)
            lock.unlock()
            let extra = headers.map { "\($0.key): \($0.value)\r\n" }.joined()
            let head = "HTTP/1.1 \(status)\r\n\(extra)Content-Type: \(type)\r\nContent-Length: \(body.count)\r\nConnection: close\r\n\r\n"
            let reply = Data(head.utf8) + body
            reply.withUnsafeBytes { _ = write(client, $0.baseAddress, reply.count) }
            close(client)
            close(fd)
        }
    }
}
