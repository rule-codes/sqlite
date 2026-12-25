#if SQL
    public import SQL

    public protocol _JSONObjectRepresentation<_Object> {
        associatedtype _Object: SQL.Table
    }

    extension SQLite.JSON.Representation: _JSONObjectRepresentation where QueryOutput: SQL.Table {
        public typealias _Object = QueryOutput
    }

    extension SQLite.JSONB.Representation: _JSONObjectRepresentation where QueryOutput: SQL.Table {
        public typealias _Object = QueryOutput
    }
#endif
