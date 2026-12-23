#ifndef SQLITE_SHIMS_H
#define SQLITE_SHIMS_H

// SQLite, and what Swift cannot call of it: sqlite3_db_config is variadic, and FTS5 gives its API through a bound
// pointer. Apple platforms have SQLite in the
// operating system; elsewhere it is the amalgamation in ../sqlite.
#if defined(__APPLE__)
#include <sqlite3.h>
#else
#include "../sqlite/sqlite3.h"
#endif

/// A quoted name that matches no column is an error, not a string literal, in statements and in schema.
/// Returns SQLite's result code.
static inline int sqlite_shims_disable_double_quoted_strings(sqlite3 *connection) {
    int code = sqlite3_db_config(connection, SQLITE_DBCONFIG_DQS_DML, 0, (void *)0);
    if (code != SQLITE_OK) return code;
    return sqlite3_db_config(connection, SQLITE_DBCONFIG_DQS_DDL, 0, (void *)0);
}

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
