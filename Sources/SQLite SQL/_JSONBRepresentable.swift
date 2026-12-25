#if SQL
    public protocol _JSONBRepresentable: _AnyJSONRepresentable {}

    extension SQLite.JSONB.Representation: _JSONBRepresentable {}
#endif
