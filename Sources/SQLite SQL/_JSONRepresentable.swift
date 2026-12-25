#if SQL
    public protocol _JSONRepresentable: _AnyJSONRepresentable {}
    extension SQLite.JSON.Representation: _JSONRepresentable {}
#endif
