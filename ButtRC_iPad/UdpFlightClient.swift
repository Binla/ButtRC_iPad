import Foundation
import Network
import Combine

final class UdpFlightClient: ObservableObject {
    @Published var isConnected: Bool = false
    @Published var lastAckAgeMs: Int = 9999
    @Published var vbatVolts: Double = 0.0
    @Published var isFcArmed: Bool = false
    @Published var isBatWarn: Bool = false
    @Published var isBatCrit: Bool = false
    @Published var batLowEnable: Bool = false
    @Published var isFlipMode: Bool = false
    @Published var isUsbPower: Bool = false
    @Published var isFcGyroEn: Bool = false
    @Published var isFcAutoTrimEn: Bool = false
    @Published var actualFreqHz: Double = 0.0
    @Published var pitchDeg: Int = 0
    @Published var rollDeg: Int = 0

    // 控制通道 (1000..2000 us)
    var ail: Int = 1500
    var ele: Int = 1500
    var thr: Int = 1000
    var rud: Int = 1500
    var arm: Int = 1000
    var emg: Int = 1000
    var gyroEn: Bool = false
    var autoTrimEn: Bool = false
    var ch6CenterMode: Int = 0 // 0=MID(1500us/0°), 1=DOWN(1000us/-2.5°), 2=UP(2000us/+2.5°)

    private var pendingCmd: UInt8 = 0x00
    private var pendingCmdBurst: Int = 0

    private var connection: NWConnection?
    private let queue = DispatchQueue(label: "com.mashin.buttrcipad.udp", qos: .userInteractive)
    private var timer: DispatchSourceTimer?
    private var lastAckTime: Date = .distantPast

    private let host = NWEndpoint.Host("192.168.4.1")
    private let port = NWEndpoint.Port(integerLiteral: 4210)

    func start() {
        stop()
        let params = NWParameters.udp
        params.allowLocalEndpointReuse = true
        let conn = NWConnection(host: host, port: port, using: params)
        connection = conn

        conn.stateUpdateHandler = { [weak self] state in
            if case .ready = state {
                self?.startReceiving()
            }
        }
        conn.start(queue: queue)

        let t = DispatchSource.makeTimerSource(queue: queue)
        t.schedule(deadline: .now(), repeating: .milliseconds(20)) // 50Hz UDP
        t.setEventHandler { [weak self] in
            self?.sendControlPacket()
            self?.updateLinkWatchdog()
        }
        t.resume()
        timer = t
    }

    func stop() {
        timer?.cancel()
        timer = nil
        connection?.cancel()
        connection = nil
    }

    func toggleBatLowProtect() {
        queue.async { [weak self] in
            guard let self = self else { return }
            self.pendingCmd = self.batLowEnable ? 0x02 : 0x01
            self.pendingCmdBurst = 10
        }
    }

    private func sendControlPacket() {
        guard let conn = connection else { return }

        var cmdByte: UInt8 = 0x00
        if pendingCmdBurst > 0 {
            cmdByte = pendingCmd
            pendingCmdBurst -= 1
            if pendingCmdBurst == 0 {
                pendingCmd = 0x00
            }
        }

        let a = UInt16(max(1000, min(2000, ail)))
        let e = UInt16(max(1000, min(2000, ele)))
        let t = UInt16(max(1000, min(2000, thr)))
        let r = UInt16(max(1000, min(2000, rud)))
        let ar = UInt16(max(1000, min(2000, arm)))
        let em = UInt16(max(1000, min(2000, emg)))

        var auxFlags: UInt8 = 0x80 // Bit 7: AUX flags valid
        if gyroEn { auxFlags |= 0x01 }
        if autoTrimEn { auxFlags |= 0x02 }
        auxFlags |= UInt8((ch6CenterMode & 0x03) << 2)

        var pkt = Data(count: 14)
        pkt[0] = UInt8((a >> 8) & 0xFF); pkt[1] = UInt8(a & 0xFF)
        pkt[2] = UInt8((e >> 8) & 0xFF); pkt[3] = UInt8(e & 0xFF)
        pkt[4] = UInt8((t >> 8) & 0xFF); pkt[5] = UInt8(t & 0xFF)
        pkt[6] = UInt8((r >> 8) & 0xFF); pkt[7] = UInt8(r & 0xFF)
        pkt[8] = UInt8((ar >> 8) & 0xFF); pkt[9] = UInt8(ar & 0xFF)
        pkt[10] = UInt8((em >> 8) & 0xFF); pkt[11] = UInt8(em & 0xFF)
        pkt[12] = cmdByte
        pkt[13] = auxFlags

        conn.send(content: pkt, completion: .contentProcessed { _ in })
    }

    private func startReceiving() {
        connection?.receiveMessage { [weak self] data, _, _, error in
            guard let self = self else { return }
            if let data = data, data.count >= 12 {
                self.parseTelemetryAck(data)
            }
            if error == nil {
                self.startReceiving()
            }
        }
    }

    private func parseTelemetryAck(_ data: Data) {
        // [A, C, K, 0x02, vH, vL, flags, freq10, pitch+90, roll+90, xor, 0x00]
        guard data[0] == 0x41, data[1] == 0x43, data[2] == 0x4B, data[3] == 0x02 else { return }
        var xorSum: UInt8 = 0
        for i in 0..<10 { xorSum ^= data[i] }
        guard xorSum == data[10] else { return }

        let vMv = (UInt16(data[4]) << 8) | UInt16(data[5])
        let flags = data[6]
        let freq10 = data[7]
        let pDeg = Int(data[8]) - 90
        let rDeg = Int(data[9]) - 90

        lastAckTime = Date()
        DispatchQueue.main.async {
            self.isConnected = true
            self.vbatVolts = Double(vMv) / 1000.0
            self.isFcArmed = (flags & (1 << 0)) != 0
            self.isBatWarn = (flags & (1 << 1)) != 0
            self.isBatCrit = (flags & (1 << 2)) != 0
            self.batLowEnable = (flags & (1 << 3)) != 0
            self.isFlipMode = (flags & (1 << 4)) != 0
            self.isUsbPower = (flags & (1 << 5)) != 0
            self.isFcGyroEn = (flags & (1 << 6)) != 0
            self.isFcAutoTrimEn = (flags & (1 << 7)) != 0
            self.actualFreqHz = Double(freq10) / 10.0
            self.pitchDeg = pDeg
            self.rollDeg = rDeg
        }
    }

    private func updateLinkWatchdog() {
        let ageMs = Int(Date().timeIntervalSince(lastAckTime) * 1000.0)
        DispatchQueue.main.async {
            self.lastAckAgeMs = ageMs
            if ageMs > 1000 {
                self.isConnected = false
            }
        }
    }
}
