import SwiftUI

struct ContentView: View {
    @StateObject private var udp = UdpFlightClient()
    @State private var isArmedSwitch: Bool = false
    @State private var isRescueSwitch: Bool = false
    @State private var isGyroEnSwitch: Bool = false
    @State private var isAutoTrimSwitch: Bool = false
    @State private var ch6Mode: Int = 0 // 0=MID(0°), 1=DOWN(-2.5°), 2=UP(+2.5°)
    @State private var thrPercent: Int = 0

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.04, green: 0.11, blue: 0.23), Color(red: 0.02, green: 0.04, blue: 0.10)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 18) {
                // 頂部狀態列
                HStack(spacing: 14) {
                    Text("MASHIN BUTTERFLY · iPad UDP")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(.cyan)

                    // UDP 連線燈號
                    HStack(spacing: 6) {
                        Circle()
                            .fill(udp.isConnected ? Color.green : Color.orange)
                            .frame(width: 10, height: 10)
                        Text(udp.isConnected ? "UDP 50Hz" : "WAITING FC")
                            .font(.system(size: 13, weight: .bold))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.08))
                    .clipShape(Capsule())

                    // 電池遙測 Badge
                    batteryBadge

                    Spacer()

                    // GYRO EN (CH9) 自穩開關
                    Button {
                        isGyroEnSwitch.toggle()
                        udp.gyroEn = isGyroEnSwitch
                    } label: {
                        Text(isGyroEnSwitch ? "🧭 GYRO: ON" : "GYRO: OFF")
                            .font(.system(size: 13, weight: .bold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(isGyroEnSwitch ? Color.cyan.opacity(0.28) : Color.white.opacity(0.08))
                            .foregroundColor(isGyroEnSwitch ? .cyan : .white)
                            .overlay(Capsule().stroke(isGyroEnSwitch ? Color.cyan : Color.white.opacity(0.3), lineWidth: 1.5))
                            .clipShape(Capsule())
                    }

                    // AUTO TRIM (CH10) 自動配平開關
                    Button {
                        isAutoTrimSwitch.toggle()
                        udp.autoTrimEn = isAutoTrimSwitch
                    } label: {
                        Text(isAutoTrimSwitch ? "⚖️ AUTO TRIM: ON" : "AUTO TRIM: OFF")
                            .font(.system(size: 13, weight: .bold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(isAutoTrimSwitch ? Color.purple.opacity(0.35) : Color.white.opacity(0.08))
                            .foregroundColor(isAutoTrimSwitch ? Color(red: 0.85, green: 0.65, blue: 1.0) : .white)
                            .overlay(Capsule().stroke(isAutoTrimSwitch ? Color.purple : Color.white.opacity(0.3), lineWidth: 1.5))
                            .clipShape(Capsule())
                    }

                    // BAT LOW 保護切換
                    Button {
                        udp.toggleBatLowProtect()
                    } label: {
                        Text(udp.batLowEnable ? "🛡️ BAT: ON" : "⚠️ BAT: OFF")
                            .font(.system(size: 13, weight: .bold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(udp.batLowEnable ? Color.green.opacity(0.25) : Color.gray.opacity(0.25))
                            .foregroundColor(udp.batLowEnable ? .green : .white)
                            .overlay(Capsule().stroke(udp.batLowEnable ? Color.green : Color.gray, lineWidth: 1.5))
                            .clipShape(Capsule())
                    }
                    .disabled(udp.isFcArmed)

                    // CH7 救機摺翼
                    Button {
                        isRescueSwitch.toggle()
                        udp.emg = isRescueSwitch ? 2000 : 1000
                    } label: {
                        Text(isRescueSwitch ? "🪂 RESCUE ON" : "CH7 NORMAL")
                            .font(.system(size: 14, weight: .bold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(isRescueSwitch ? Color.orange.opacity(0.35) : Color.white.opacity(0.08))
                            .foregroundColor(isRescueSwitch ? .orange : .white)
                            .overlay(Capsule().stroke(isRescueSwitch ? Color.orange : Color.white.opacity(0.3), lineWidth: 1.5))
                            .clipShape(Capsule())
                    }

                    // 解鎖 / 上鎖主開關
                    Button {
                        isArmedSwitch.toggle()
                        udp.arm = isArmedSwitch ? 2000 : 1000
                    } label: {
                        Text(isArmedSwitch ? "ARMED" : "DISARMED")
                            .font(.system(size: 15, weight: .heavy))
                            .padding(.horizontal, 20)
                            .padding(.vertical, 8)
                            .background(isArmedSwitch ? Color.red : Color.green.opacity(0.25))
                            .foregroundColor(.white)
                            .overlay(Capsule().stroke(isArmedSwitch ? Color.red : Color.green, lineWidth: 2))
                            .clipShape(Capsule())
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)

                Spacer()

                // 主操控區：左搖桿 + 中央儀表 + 右搖桿
                HStack(alignment: .center, spacing: 28) {
                    JoystickView(title: "THROTTLE / RUDDER", isLeftThrottleStick: true) { x, y in
                        udp.rud = Int(round(1500.0 + x * 500.0))
                        let thrVal = Int(round(1500.0 + y * 500.0))
                        udp.thr = thrVal
                        thrPercent = max(0, min(100, Int(round(Double(thrVal - 1000) / 10.0))))
                    }

                    // 中央遙測儀表板
                    VStack(spacing: 14) {
                        HStack(spacing: 14) {
                            telemetryCard(title: "FLAP FREQ", value: String(format: "%.1f Hz", udp.actualFreqHz), color: .cyan)
                            telemetryCard(title: "THROTTLE", value: "\(thrPercent)%", color: .yellow)
                        }
                        HStack(spacing: 14) {
                            telemetryCard(title: "ROLL / PITCH", value: "\(udp.rollDeg)° / \(udp.pitchDeg)°", color: .white)
                            telemetryCard(
                                title: "MODE",
                                value: udp.isFlipMode ? "FLIP (倒飛)" : "NORMAL",
                                color: udp.isFlipMode ? .purple : .green
                            )
                        }
                        // CH6 Center 三段俯仰基準偏置 (-2.5° / 0° / +2.5°)
                        HStack(spacing: 8) {
                            ch6SegmentButton(title: "⬇ -2.5°", mode: 1, activeColor: .orange)
                            ch6SegmentButton(title: "CH6 0°", mode: 0, activeColor: .cyan)
                            ch6SegmentButton(title: "⬆ +2.5°", mode: 2, activeColor: .green)
                        }
                        .padding(4)
                        .background(Color.white.opacity(0.06))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.cyan.opacity(0.3), lineWidth: 1))
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                        Text("請先連上飛控 Wi-Fi：Butterfly-FC (192.168.4.1)\n開機 10 秒內無接收機訊號即自動由 UDP 接管")
                            .font(.system(size: 13))
                            .multilineTextAlignment(.center)
                            .foregroundColor(.gray)
                            .padding(.top, 4)
                    }
                    .frame(maxWidth: 340)

                    JoystickView(title: "ELEVATOR / AILERON", isLeftThrottleStick: false) { x, y in
                        udp.ail = Int(round(1500.0 + x * 500.0))
                        udp.ele = Int(round(1500.0 + y * 500.0))
                    }
                }
                .padding(.horizontal, 24)

                Spacer()
            }
        }
        .onAppear { udp.start() }
        .onDisappear { udp.stop() }
    }

    private var batteryBadge: some View {
        let label: String
        let col: Color
        if !udp.isConnected {
            label = "🔋 --.-V"
            col = .gray
        } else if udp.isUsbPower {
            label = "⚡ USB"
            col = .cyan
        } else if udp.isBatCrit {
            label = String(format: "⚠️ %.2fV CRIT!", udp.vbatVolts)
            col = .red
        } else if udp.isBatWarn {
            label = String(format: "⚠️ %.2fV LOW", udp.vbatVolts)
            col = .yellow
        } else {
            label = String(format: "🔋 %.2fV", udp.vbatVolts)
            col = .green
        }

        return Text(label)
            .font(.system(size: 14, weight: .bold, design: .monospaced))
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(col.opacity(0.2))
            .foregroundColor(col)
            .overlay(Capsule().stroke(col, lineWidth: 1.5))
            .clipShape(Capsule())
    }

    private func ch6SegmentButton(title: String, mode: Int, activeColor: Color) -> some View {
        let isSelected = (ch6Mode == mode)
        return Button {
            ch6Mode = mode
            udp.ch6CenterMode = mode
        } label: {
            Text(title)
                .font(.system(size: 13, weight: .bold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(isSelected ? activeColor.opacity(0.30) : Color.clear)
                .foregroundColor(isSelected ? activeColor : .gray)
                .clipShape(RoundedRectangle(cornerRadius: 9))
        }
    }

    private func telemetryCard(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(Color(red: 0.65, green: 0.78, blue: 0.90))
            Text(value)
                .font(.system(size: 22, weight: .heavy, design: .monospaced))
                .foregroundColor(color)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color(red: 0.07, green: 0.17, blue: 0.30))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.cyan.opacity(0.35), lineWidth: 1.5))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}
