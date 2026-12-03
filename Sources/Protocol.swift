import Foundation
import CoreBluetooth

/// Bluetooth message format from the Anki Drive SDK
enum Anki {
    static let service = CBUUID(string: "BE15BEEF-6186-407E-8381-0BD89C4D8DF4")
    static let readChar = CBUUID(string: "BE15BEE0-6186-407E-8381-0BD89C4D8DF4")
    static let writeChar = CBUUID(string: "BE15BEE1-6186-407E-8381-0BD89C4D8DF4")

    static let batteryRes: UInt8 = 0x1b
    static let position: UInt8 = 0x27
    static let delocalized: UInt8 = 0x2b

    /// Track piece ID of the start/finish line
    static let startPiece: UInt8 = 33
    /// Offsets of the 4 lanes from the road center (mm)
    static let lanes: [Float] = [-68, -23, 23, 68]
    static let maxSpeed = 1200

    private static func message(_ id: UInt8, _ payload: [UInt8] = []) -> Data {
        Data([UInt8(payload.count + 1), id] + payload)
    }
    private static func le<T: FixedWidthInteger>(_ v: T) -> [UInt8] {
        withUnsafeBytes(of: v.littleEndian, Array.init)
    }
    private static func le(_ v: Float) -> [UInt8] {
        withUnsafeBytes(of: v.bitPattern.littleEndian, Array.init)
    }

    static func sdkMode() -> Data { message(0x90, [1, 0x01]) }
    static func batteryRequest() -> Data { message(0x1a) }

    static func speed(_ speed: Int, accel: Int = 25000) -> Data {
        message(0x24, le(Int16(speed)) + le(Int16(accel)) + [0])
    }
    static func offset(_ mm: Float) -> Data {
        message(0x2c, le(mm))
    }
    static func changeLane(_ mm: Float, hSpeed: UInt16 = 600, hAccel: UInt16 = 6000) -> Data {
        message(0x25, le(hSpeed) + le(hAccel) + le(mm) + [0, 0])
    }
    /// Engine light color (each 0–14)
    static func color(r: UInt8, g: UInt8, b: UInt8) -> Data {
        var p: [UInt8] = [3]
        for (channel, value) in [(UInt8(0), r), (3, g), (2, b)] {
            p += [channel, 0, value, value, 0]
        }
        return message(0x33, p)
    }
}
