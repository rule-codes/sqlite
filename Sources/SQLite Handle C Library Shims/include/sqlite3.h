#ifndef SQLITE_C_LIBRARY_H
#define SQLITE_C_LIBRARY_H

// The header of the SQLite this product links: the operating system's on Apple platforms, the copy in ../sqlite
// elsewhere. A C target includes <sqlite3.h> and gets this one.
#if defined(__APPLE__)
#include_next <sqlite3.h>
#else
#include "../sqlite/sqlite3.h"
#endif

#endif
