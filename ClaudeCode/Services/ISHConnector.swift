import Foundation
import Combine

/// 连接 iSH 的 PTY Unix Socket
/// iSH 在其 App Group 容器中暴露 PTY socket
final class ISHConnector: NSObject {
    private var socket: SocketHandle?
    private var inputPipe: Pipe?
    private var readTask: DispatchSourceRead?
    private var isRunning = false
    private let queue = DispatchQueue(label: "com.claudecode.ish", qos: .userInitiated)
    
    /// 终端输出流（供 SwiftTerm 订阅）
    let outputSubject = PassthroughSubject<Data, Never>()
    
    /// 连接状态
    @Published private(set) var isConnected = false
    
    /// iSH PTY Socket 路径
    private var socketPath: String? {
        guard let container = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: AppConfig.appGroupID) else {
            return nil
        }
        return container
            .appendingPathComponent("ish")
            .appendingPathComponent("pty.sock")
            .path
    }
    
    /// 备用：iSH 默认 socket 路径
    private var fallbackSocketPaths: [String] {
        let paths: [String] = []
        if let container = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: AppConfig.appGroupID) {
            let ishDir = container.appendingPathComponent("ish")
            paths.append(ishDir.appendingPathComponent("pty.sock").path)
            paths.append(ishDir.appendingPathComponent("shell.sock").path)
            paths.append(container.appendingPathComponent("ish-shell.sock").path)
        }
        // 也可能在 iSH 自身的 group
        if let ishContainer = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: "group.net.ish-app.ish") {
            paths.append(ishContainer.appendingPathComponent("pty.sock").path)
            paths.append(ishContainer.appendingPathComponent("shell.sock").path)
        }
        return paths
    }
    
    /// 连接到 iSH PTY
    @discardableResult
    func connect() -> Bool {
        // 查找可用 socket
        let path = findAvailableSocket()
        guard let path = path else {
            print("[ISH] 未找到可用的 PTY socket")
            return false
        }
        
        print("[ISH] 连接到: \(path)")
        guard let fd = socket(AF_UNIX, SOCK_STREAM, 0) else {
            print("[ISH] 无法创建 socket")
            return false
        }
        
        var addr = sockaddr_un()
        addr.sun_family = sa_family_t(AF_UNIX)
        
        // 限制路径长度
        let pathData = Array(path.prefix(SocketHandle.sunPathLength - 1))
        withUnsafeMutableBytes(of: &addr.sun_path) { ptr in
            for (i, byte) in pathData.enumerated() {
                ptr[i] = byte
            }
        }
        
        let addrPtr = withUnsafePointer(to: &addr) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { $0 }
        }
        
        let result = connect(fd, addrPtr, socklen_t(MemoryLayout<sockaddr_un>.size))
        guard result == 0 else {
            let err = String(cString: strerror(errno))
            print("[ISH] 连接失败: \(err)")
            close(fd)
            return false
        }
        
        socket = SocketHandle(fd: fd)
        isConnected = true
        isRunning = true
        
        // 启动读取循环
        startReadLoop()
        
        print("[ISH] 连接成功")
        return true
    }
    
    /// 向 iSH 发送命令
    func send(_ data: Data) {
        guard isRunning, let socket = socket else { return }
        queue.async { [weak self] in
            guard let self, let socket = self.socket else { return }
            var buffer = [UInt8](data)
            _ = socket.write(&buffer)
        }
    }
    
    /// 发送字符串命令
    func sendCommand(_ command: String) {
        send(Data(command.utf8))
    }
    
    /// 断开连接
    func disconnect() {
        isRunning = false
        readTask?.cancel()
        readTask = nil
        if let socket = socket {
            close(socket.fileDescriptor)
        }
        socket = nil
        isConnected = false
    }
    
    deinit {
        disconnect()
    }
    
    // MARK: - Private
    
    private func startReadLoop() {
        guard let socket = socket else { return }
        let source = DispatchSourceRead.makeHandle(
            type: .read,
            fileDescriptor: socket.fileDescriptor,
            queue: queue
        )
        source.setEventHandler { [weak self] in
            guard let self else { return }
            var buffer = [UInt8](repeating: 0, count: 8192)
            let bytesRead = read(socket.fileDescriptor, &buffer, buffer.count)
            if bytesRead > 0 {
                let data = Data(buffer[0..<bytesRead])
                self.outputSubject.send(data)
            } else if bytesRead == 0 {
                source.cancel()
                self.isRunning = false
            }
        }
        source.setCancelHandler { [weak self] in
            self?.socket?.close()
        }
        readTask = source
        source.resume()
    }
    
    private func findAvailableSocket() -> String? {
        // 先试 app group 内的路径
        if let path = socketPath, FileManager.default.fileExists(atPath: path) {
            return path
        }
        // 再试其他可能位置
        for path in fallbackSocketPaths {
            if FileManager.default.fileExists(atPath: path) {
                return path
            }
        }
        return nil
    }
}

/// 简单 Socket 封装
struct SocketHandle {
    let fileDescriptor: Int32
    
    init(fd: Int32) {
        self.fileDescriptor = fd
    }
    
    @discardableResult
    func write(_ buffer: inout [UInt8]) -> Int32 {
        var data = buffer
        return withUnsafeMutablePointer(to: &data) { ptr in
            ptr.withMemoryRebound(to: UInt8.self, capacity: data.count) {
                write(self.fileDescriptor, $0, data.count)
            }
        }
    }
    
    func close() {
        Foundation.close(fileDescriptor)
    }
    
    static var sunPathLength: Int {
        #if arch(arm64)
        return 104
        #else
        return 104
        #endif
    }
}
