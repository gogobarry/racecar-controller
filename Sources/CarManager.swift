import Foundation
import CoreBluetooth

final class Car: NSObject, ObservableObject, Identifiable, CBPeripheralDelegate {
    let peripheral: CBPeripheral
    var id: UUID { peripheral.identifier }
    let name: String

    @Published var connected = false
    @Published var speed = 0
    @Published var lane = 1
    @Published var battery: Double?
    @Published var laps = 0
    @Published var lastLap: TimeInterval?
    @Published var bestLap: TimeInterval?
    @Published var offTrack = false

    private var writeChar: CBCharacteristic?
    private var lastPiece: UInt8?
    private var lapStart: Date?
    private var batteryTimer: Timer?

    init(peripheral: CBPeripheral, name: String) {
        self.peripheral = peripheral
        self.name = name
        super.init()
        peripheral.delegate = self
    }

    // MARK: Commands
    func send(_ data: Data) {
        guard let c = writeChar else { return }
        let type: CBCharacteristicWriteType = c.properties.contains(.writeWithoutResponse) ? .withoutResponse : .withResponse
        peripheral.writeValue(data, for: c, type: type)
    }

    func setSpeed(_ s: Int) {
        speed = max(0, min(Anki.maxSpeed, s))
        send(Anki.speed(speed))
    }

    func setLane(_ i: Int) {
        lane = max(0, min(3, i))
        send(Anki.offset(0))
        send(Anki.changeLane(Anki.lanes[lane]))
    }

    func setColor(r: UInt8, g: UInt8, b: UInt8) { send(Anki.color(r: r, g: g, b: b)) }

    func resetLaps() {
        laps = 0; lastLap = nil; bestLap = nil; lapStart = nil
    }

    // MARK: Setup after connecting
    func discover() { peripheral.discoverServices([Anki.service]) }

    func didDisconnect() {
        connected = false
        writeChar = nil
        batteryTimer?.invalidate()
    }

    func peripheral(_ p: CBPeripheral, didDiscoverServices error: Error?) {
        guard let svc = p.services?.first(where: { $0.uuid == Anki.service }) else { return }
        p.discoverCharacteristics([Anki.readChar, Anki.writeChar], for: svc)
    }

    func peripheral(_ p: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        for c in service.characteristics ?? [] {
            if c.uuid == Anki.readChar { p.setNotifyValue(true, for: c) }
            if c.uuid == Anki.writeChar { writeChar = c }
        }
        guard writeChar != nil else { return }
        send(Anki.sdkMode())
        send(Anki.offset(Anki.lanes[lane]))
        send(Anki.batteryRequest())
        connected = true
        batteryTimer = Timer.scheduledTimer(withTimeInterval: 15, repeats: true) { [weak self] _ in
            self?.send(Anki.batteryRequest())
        }
    }

    func peripheral(_ p: CBPeripheral, didUpdateValueFor c: CBCharacteristic, error: Error?) {
        guard let d = c.value, d.count >= 2 else { return }
        let bytes = [UInt8](d)
        switch bytes[1] {
        case Anki.batteryRes where bytes.count >= 4:
            battery = Double(UInt16(bytes[2]) | UInt16(bytes[3]) << 8) / 1000
        case Anki.position where bytes.count >= 4:
            offTrack = false
            let piece = bytes[3]
            if piece == Anki.startPiece && lastPiece != Anki.startPiece { lap() }
            lastPiece = piece
        case Anki.delocalized:
            offTrack = true
        default: break
        }
    }

    private func lap() {
        let now = Date()
        if let start = lapStart {
            let t = now.timeIntervalSince(start)
            lastLap = t
            laps += 1
            if bestLap == nil || t < bestLap! { bestLap = t }
        }
        lapStart = now
    }
}

final class CarManager: NSObject, ObservableObject, CBCentralManagerDelegate {
    @Published var cars: [Car] = []
    @Published var found: [CBPeripheral] = []
    @Published var scanning = false
    @Published var bluetoothState: CBManagerState = .unknown
    @Published var countdown: Int?

    private var central: CBCentralManager!
    private var names: [UUID: String] = [:]

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: nil)
    }

    func name(for p: CBPeripheral) -> String { names[p.identifier] ?? p.name ?? "Car" }

    func startScan() {
        guard central.state == .poweredOn else { return }
        found.removeAll()
        scanning = true
        central.scanForPeripherals(withServices: [Anki.service], options: nil)
    }

    func stopScan() {
        scanning = false
        central.stopScan()
    }

    func connect(_ p: CBPeripheral) {
        guard !cars.contains(where: { $0.id == p.identifier }) else { return }
        let car = Car(peripheral: p, name: name(for: p))
        cars.append(car)
        found.removeAll { $0.identifier == p.identifier }
        central.connect(p, options: nil)
    }

    func disconnect(_ car: Car) {
        car.setSpeed(0)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            self.central.cancelPeripheralConnection(car.peripheral)
            self.cars.removeAll { $0.id == car.id }
        }
    }

    func stopAll() { cars.forEach { $0.setSpeed(0) } }

    func startRace() {
        cars.forEach { $0.resetLaps() }
        countdown = 3
        func tick() {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                guard let c = self.countdown else { return }
                if c > 1 { self.countdown = c - 1; tick() }
                else {
                    self.countdown = nil
                    self.cars.forEach { $0.setSpeed($0.speed > 0 ? $0.speed : 600) }
                }
            }
        }
        tick()
    }

    // MARK: CBCentralManagerDelegate
    func centralManagerDidUpdateState(_ c: CBCentralManager) {
        bluetoothState = c.state
    }

    func centralManager(_ c: CBCentralManager, didDiscover p: CBPeripheral,
                        advertisementData ad: [String: Any], rssi: NSNumber) {
        if let n = ad[CBAdvertisementDataLocalNameKey] as? String, !n.isEmpty {
            names[p.identifier] = n.trimmingCharacters(in: .whitespaces)
        }
        guard !found.contains(where: { $0.identifier == p.identifier }),
              !cars.contains(where: { $0.id == p.identifier }) else { return }
        found.append(p)
    }

    func centralManager(_ c: CBCentralManager, didConnect p: CBPeripheral) {
        cars.first { $0.id == p.identifier }?.discover()
    }

    func centralManager(_ c: CBCentralManager, didFailToConnect p: CBPeripheral, error: Error?) {
        cars.removeAll { $0.id == p.identifier }
    }

    func centralManager(_ c: CBCentralManager, didDisconnectPeripheral p: CBPeripheral, error: Error?) {
        if let car = cars.first(where: { $0.id == p.identifier }) {
            car.didDisconnect()
            cars.removeAll { $0.id == p.identifier }
        }
    }
}
