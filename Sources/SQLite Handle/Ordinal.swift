internal import Ordinal
internal import SQLite_Handle_Error

extension Ordinal {
    @inline(__always)
    func position(below count: Int32) throws(SQLite.Error) -> Int32 {
        let position = UInt(bitPattern: Int(bitPattern: self))
        guard position < UInt(UInt32(bitPattern: count)) else {
            throw SQLite.Error(extendedCode: .range, message: "no column \(self)")
        }
        return Int32(truncatingIfNeeded: position)
    }
}
