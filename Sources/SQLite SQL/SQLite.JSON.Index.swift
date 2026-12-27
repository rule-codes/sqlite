#if SQL
    public import Cardinal
    public import Ordinal

    extension SQLite.JSON {
        @frozen public enum Index: Hashable, Sendable {
            case position(Ordinal)

            case back(Cardinal)
        }
    }

    extension SQLite.JSON.Index: ExpressibleByIntegerLiteral {
        public init(integerLiteral value: Int64) {
            self = value < 0 ? .back(Cardinal(UInt(clamping: value.magnitude))) : .position(Ordinal(UInt(clamping: value.magnitude)))
        }
    }

    extension SQLite.JSON.Index {
        var pathComponent: String {
            switch self {
            case .position(let position): "[\(position)]"
            case .back(let distance): "[#-\(distance)]"
            }
        }
    }
#endif
