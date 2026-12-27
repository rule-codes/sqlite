#ifndef SQLITE_SHIMS_H
#define SQLITE_SHIMS_H

// What Swift cannot call of SQLite: sqlite3_db_config is variadic, and FTS5 gives its API through a bound pointer.
// The library and its header are those of the target SQLite C Library Shims.
#include <sqlite3.h>

/// A quoted name that matches no column is an error, not a string literal, in statements and in schema.
/// Returns SQLite's result code.
static inline int sqlite_shims_disable_double_quoted_strings(sqlite3 *connection) {
    int code = sqlite3_db_config(connection, SQLITE_DBCONFIG_DQS_DML, 0, (void *)0);
    if (code != SQLITE_OK) return code;
    return sqlite3_db_config(connection, SQLITE_DBCONFIG_DQS_DDL, 0, (void *)0);
}

/// The function SQLite calls with the arguments of one call of a scalar function or one row of an aggregate.
typedef void (*sqlite_shims_call)(sqlite3_context *, int, sqlite3_value **);

/// The function a tokenizer of FTS5 hands each of its tokens to.
typedef int (*sqlite_shims_fts5_token)(void *, int, const char *, int, int, int);

/// The FTS5 extension's API of a connection, by the way SQLite documents it; null where FTS5 is not compiled in.
static inline fts5_api *sqlite_shims_fts5(sqlite3 *connection) {
    fts5_api *api = 0;
    sqlite3_stmt *statement = 0;
    if (sqlite3_prepare_v2(connection, "SELECT fts5(?1)", -1, &statement, 0) == SQLITE_OK) {
        sqlite3_bind_pointer(statement, 1, (void *)&api, "fts5_api_ptr", 0);
        sqlite3_step(statement);
    }
    sqlite3_finalize(statement);
    return api;
}

#endif
