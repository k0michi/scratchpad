import Foundation

extension UUID {
    /// Creates a UUID version 7 (RFC 9562): a 48-bit Unix timestamp in
    /// milliseconds followed by random bits, so IDs sort by creation time.
    static func v7(at date: Date = Date()) -> UUID {
        let millis = UInt64(max(0, (date.timeIntervalSince1970 * 1000).rounded(.down)))
        var rng = SystemRandomNumberGenerator()
        var bytes = (0..<16).map { _ in UInt8.random(in: .min ... .max, using: &rng) }

        for i in 0..<6 {
            bytes[i] = UInt8(truncatingIfNeeded: millis >> (8 * (5 - i)))
        }
        bytes[6] = (bytes[6] & 0x0F) | 0x70  // version 7
        bytes[8] = (bytes[8] & 0x3F) | 0x80  // RFC 9562 variant

        return UUID(uuid: (
            bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
            bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]
        ))
    }

    /// The UUID version number (the high nibble of byte 6).
    var version: Int {
        Int(uuid.6 >> 4)
    }

    /// The creation time embedded in a version 7 UUID, or `nil` for other versions.
    var v7Date: Date? {
        guard version == 7 else { return nil }
        let b = uuid
        let millis = [b.0, b.1, b.2, b.3, b.4, b.5].reduce(UInt64(0)) { $0 << 8 | UInt64($1) }
        return Date(timeIntervalSince1970: Double(millis) / 1000)
    }
}
