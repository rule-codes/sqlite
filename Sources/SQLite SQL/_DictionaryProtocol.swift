#if SQL
    public protocol _DictionaryProtocol<Key, Value> {
        associatedtype Key: Hashable
        associatedtype Value
    }

    extension Dictionary: _DictionaryProtocol {}
#endif
