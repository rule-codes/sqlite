import SQLite_C_Library_Shims
import Testing

@Suite
struct `SQLite C Library Shims Tests` {

    @Test
    func `an FTS3 table answers the queries of the enhanced syntax, with parentheses`() throws {
        let database = try Database()
        try database.run(
            """
            CREATE VIRTUAL TABLE docs USING fts3();
            INSERT INTO docs(docid, content) VALUES(1, 'a database is a software system');
            INSERT INTO docs(docid, content) VALUES(2, 'sqlite is a software system');
            INSERT INTO docs(docid, content) VALUES(3, 'sqlite is a database');
            """
        )
        #expect(try database.integers("SELECT docid FROM docs WHERE docs MATCH 'sqlite AND database'") == [3])
        #expect(try database.integers("SELECT docid FROM docs WHERE docs MATCH 'database OR sqlite'") == [1, 2, 3])
        #expect(try database.integers("SELECT docid FROM docs WHERE docs MATCH 'database NOT sqlite'") == [1])
        #expect(
            try database.integers("SELECT docid FROM docs WHERE docs MATCH '(database OR sqlite) NOT software'") == [3]
        )
    }

    @Test
    func `an FTS4 table takes columns, prefix indexes and FTS4 options`() throws {
        let database = try Database()
        try database.run(
            """
            CREATE VIRTUAL TABLE mail USING fts4(subject, body, prefix="2,4", order=DESC);
            INSERT INTO mail(docid, subject, body) VALUES(1, 'software feedback', 'found it too slow');
            INSERT INTO mail(docid, subject, body) VALUES(2, 'software feedback', 'no feedback');
            INSERT INTO mail(docid, subject, body) VALUES(3, 'slow lunch order', 'was a software problem');
            """
        )
        #expect(try database.integers("SELECT docid FROM mail WHERE subject MATCH 'software'") == [2, 1])
        #expect(try database.integers("SELECT docid FROM mail WHERE body MATCH 'feed*'") == [2])
        #expect(try database.integers("SELECT docid FROM mail WHERE mail MATCH 'slow'") == [3, 1])
    }

    @Test
    func `an R-tree table finds the boxes within a box`() throws {
        let database = try Database()
        try database.run(
            """
            CREATE VIRTUAL TABLE demo_index USING rtree(id, minX, maxX, minY, maxY);
            INSERT INTO demo_index VALUES(1, -80.7749, -80.7747, 35.3776, 35.3778);
            INSERT INTO demo_index VALUES(2, -81.0, -79.6, 35.0, 36.2);
            """
        )
        #expect(try database.integers("SELECT id FROM demo_index WHERE id = 1") == [1])
        #expect(
            try database.integers(
                "SELECT id FROM demo_index WHERE minX >= -81.08 AND maxX <= -80.58 AND minY >= 35.00 AND maxY <= 35.44"
            ) == [1]
        )
        #expect(
            try database.integers("SELECT id FROM demo_index WHERE maxX >= -81.1 AND minX <= -81.0 ORDER BY id") == [2]
        )
    }
}

private struct Failure: Swift.Error {
    let code: Int32
    let message: String
}

@safe
private final class Database {
    let connection: OpaquePointer

    init() throws {
        var opened: OpaquePointer?
        let code = unsafe sqlite3_open(":memory:", &opened)
        guard code == SQLITE_OK, let connection = unsafe opened else { throw Failure(code: code, message: "open") }
        unsafe self.connection = connection
    }

    deinit {
        unsafe sqlite3_close(connection)
    }

    var failure: Failure {
        unsafe Failure(code: sqlite3_errcode(connection), message: String(cString: sqlite3_errmsg(connection)))
    }

    func run(_ sql: String) throws {
        guard unsafe sqlite3_exec(connection, sql, nil, nil, nil) == SQLITE_OK else { throw failure }
    }

    func integers(_ sql: String) throws -> [Int64] {
        var statement: OpaquePointer?
        guard unsafe sqlite3_prepare_v2(connection, sql, -1, &statement, nil) == SQLITE_OK else { throw failure }
        defer { unsafe sqlite3_finalize(statement) }
        var values: [Int64] = []
        while true {
            switch unsafe sqlite3_step(statement) {
            case SQLITE_ROW: unsafe values.append(sqlite3_column_int64(statement, 0))

            case SQLITE_DONE: return values

            default: throw failure
            }
        }
    }
}
