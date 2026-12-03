import SwiftUI
import CoreBluetooth

struct ContentView: View {
    @EnvironmentObject var manager: CarManager
    @State private var showScan = false

    var body: some View {
        NavigationStack {
            ZStack {
                ScrollView {
                    VStack(spacing: 16) {
                        if manager.bluetoothState == .poweredOff {
                            Banner(text: "Bluetooth is off. Turn it on in Settings.")
                        } else if manager.bluetoothState == .unauthorized {
                            Banner(text: "Bluetooth access is off. Allow it in Settings → RaceCar.")
                        } else if manager.bluetoothState == .unsupported,
                                  !ProcessInfo.processInfo.arguments.contains("-screenshot") {
                            Banner(text: "Bluetooth isn't available on this device. Run the app on a real iPhone.")
                        }

                        if manager.cars.isEmpty {
                            EmptyState { showScan = true }
                        } else {
                            ForEach(manager.cars) { car in
                                CarCard(car: car)
                            }
                        }
                    }
                    .padding(16)
                    .padding(.bottom, 90)
                }

                if !manager.cars.isEmpty {
                    VStack {
                        Spacer()
                        HStack(spacing: 12) {
                            Button { manager.startRace() } label: {
                                Label("Start Race", systemImage: "flag.checkered")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            Button(role: .destructive) { manager.stopAll() } label: {
                                Label("Stop All", systemImage: "stop.fill")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.red)
                        }
                        .controlSize(.large)
                        .padding(16)
                        .background(.ultraThinMaterial)
                    }
                }

                if let n = manager.countdown {
                    Text("\(n)")
                        .font(.system(size: 140, weight: .black, design: .rounded))
                        .foregroundStyle(.yellow)
                        .shadow(radius: 20)
                        .transition(.scale)
                }
            }
            .navigationTitle("RaceCar")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showScan = true } label: { Image(systemName: "plus.circle.fill") }
                }
            }
            .sheet(isPresented: $showScan) { ScanSheet() }
        }
    }
}

struct Banner: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.subheadline)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(Color.orange.opacity(0.2), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.orange))
    }
}

struct EmptyState: View {
    let action: () -> Void
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "car.side.fill")
                .font(.system(size: 64))
                .foregroundStyle(.blue)
            Text("No cars connected").font(.title3.bold())
            Text("Wake your car, place it on the track,\nthen tap the button below.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button(action: action) {
                Label("Find Cars", systemImage: "antenna.radiowaves.left.and.right")
                    .frame(maxWidth: 220)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(.top, 80)
    }
}

struct ScanSheet: View {
    @EnvironmentObject var manager: CarManager
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            List {
                if manager.found.isEmpty {
                    HStack(spacing: 12) {
                        ProgressView()
                        Text("Looking for nearby cars...").foregroundStyle(.secondary)
                    }
                }
                ForEach(manager.found, id: \.identifier) { p in
                    Button {
                        manager.connect(p)
                        dismiss()
                    } label: {
                        Label(manager.name(for: p), systemImage: "car.fill")
                    }
                }
            }
            .navigationTitle("Connect a Car")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("Close") { dismiss() } }
            }
        }
        .presentationDetents([.medium])
        .onAppear { manager.startScan() }
        .onDisappear { manager.stopScan() }
    }
}

struct CarCard: View {
    @EnvironmentObject var manager: CarManager
    @ObservedObject var car: Car

    private let colors: [(Color, UInt8, UInt8, UInt8)] = [
        (.red, 14, 0, 0), (.green, 0, 14, 0), (.blue, 0, 0, 14),
        (.orange, 14, 8, 0), (.purple, 10, 0, 14), (.white, 14, 14, 14),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(car.name).font(.title3.bold())
                Spacer()
                if !car.connected {
                    ProgressView().controlSize(.small)
                    Text("Connecting").font(.caption).foregroundStyle(.secondary)
                } else if let b = car.battery {
                    Label(String(format: "%.2fV", b), systemImage: "battery.75")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Menu {
                    Button("Reset Laps") { car.resetLaps() }
                    Button("Disconnect", role: .destructive) { manager.disconnect(car) }
                } label: {
                    Image(systemName: "ellipsis.circle").font(.title3)
                }
            }

            if car.offTrack {
                Text("Off track. Put the car back on the track.")
                    .font(.caption).foregroundStyle(.orange)
            }

            // Speed
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Speed").foregroundStyle(.secondary)
                    Spacer()
                    Text("\(car.speed) mm/s").monospacedDigit()
                }
                .font(.subheadline)
                Slider(value: Binding(
                    get: { Double(car.speed) },
                    set: { car.setSpeed(Int($0)) }
                ), in: 0...Double(Anki.maxSpeed), step: 50)
                HStack(spacing: 10) {
                    BigButton(icon: "minus") { car.setSpeed(car.speed - 100) }
                    BigButton(icon: "stop.fill", tint: .red) { car.setSpeed(0) }
                    BigButton(icon: "plus") { car.setSpeed(car.speed + 100) }
                }
            }

            // Lane
            VStack(alignment: .leading, spacing: 6) {
                Text("Lane").font(.subheadline).foregroundStyle(.secondary)
                HStack(spacing: 10) {
                    BigButton(icon: "arrow.left") { car.setLane(car.lane - 1) }
                    HStack(spacing: 4) {
                        ForEach(0..<4) { i in
                            RoundedRectangle(cornerRadius: 4)
                                .fill(i == car.lane ? Color.blue : Color.gray.opacity(0.3))
                                .frame(height: 44)
                                .onTapGesture { car.setLane(i) }
                        }
                    }
                    BigButton(icon: "arrow.right") { car.setLane(car.lane + 1) }
                }
            }

            // Lights
            HStack(spacing: 10) {
                Text("Lights").font(.subheadline).foregroundStyle(.secondary)
                ForEach(0..<colors.count, id: \.self) { i in
                    let c = colors[i]
                    Circle().fill(c.0).frame(width: 30, height: 30)
                        .onTapGesture { car.setColor(r: c.1, g: c.2, b: c.3) }
                }
            }

            // Lap stats
            HStack(spacing: 8) {
                Stat(value: "\(car.laps)", label: "Laps")
                Stat(value: fmt(car.lastLap), label: "Last Lap")
                Stat(value: fmt(car.bestLap), label: "Best Lap")
            }
        }
        .padding(16)
        .background(Color(white: 0.11), in: RoundedRectangle(cornerRadius: 18))
        .disabled(!car.connected)
        .opacity(car.connected ? 1 : 0.6)
    }

    private func fmt(_ t: TimeInterval?) -> String {
        guard let t else { return "–" }
        return String(format: "%.2fs", t)
    }
}

struct BigButton: View {
    let icon: String
    var tint: Color = .blue
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.title2.bold())
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .tint(tint)
    }
}

struct Stat: View {
    let value: String
    let label: String
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.headline).monospacedDigit()
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color.black.opacity(0.5), in: RoundedRectangle(cornerRadius: 10))
    }
}
