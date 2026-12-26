# sqlite

Use this package when your app keeps its data in an SQLite file and you want to read, write and observe it with typed statements, without importing the driver underneath.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/sqlite", branch: "main", traits: ["SQL"])`
- `.product(name: "SQLite Handle", package: "sqlite")`
- `.product(name: "SQLite Handle Error", package: "sqlite")`
- `.product(name: "SQLite Handle Dialect", package: "sqlite")`
- `.product(name: "SQLite Handle C Library Shims", package: "sqlite")`
- `.product(name: "SQLite SQL", package: "sqlite")`
- `.product(name: "SQLite", package: "sqlite")`
- `.product(name: "SQLite Rebuild", package: "sqlite")`
- `.product(name: "SQLite File System Integration", package: "sqlite")`
- `.product(name: "SQLite SwiftUI", package: "sqlite")`
- `.product(name: "SQLite Rekeying", package: "sqlite")`
- `.product(name: "SQLite CloudKit", package: "sqlite")`
- `.product(name: "SQLite CloudKit UIKit", package: "sqlite")`
- `.product(name: "SQLite CloudKit Test Support", package: "sqlite")`
- `.product(name: "SQLite Test Support", package: "sqlite")`
- `.product(name: "SQLite Test", package: "sqlite")`

## Products

- `SQLite Handle` (library)
- `SQLite Handle Error` (library)
- `SQLite Handle Dialect` (library)
- `SQLite Handle C Library Shims` (library)
- `SQLite SQL` (library)
- `SQLite` (library)
- `SQLite Rebuild` (library)
- `SQLite Dependency` (library)
- `SQLite File System Integration` (library)
- `SQLite SwiftUI` (library)
- `SQLite Rekeying` (library)
- `SQLite CloudKit` (library)
- `SQLite CloudKit UIKit` (library)
- `SQLite CloudKit Test Support` (library)
- `SQLite Test Support` (library)
- `SQLite Test` (library)

## Traits

Without a trait the package is SQLite itself: its C library, and a connection and prepared statements that you drive yourself, with no hook, pragma or setting installed. A package that takes only the `SQLite Handle` products names no trait and resolves nothing of the rest. Everything else, the statements, the database and what stands on them, needs the trait `SQL`. No other trait switches `SQL` on ([toolchain-issues#49](https://github.com/rule-codes/toolchain-issues/issues/49)), so name it beside them: `traits: ["SQL", "Observation"]`.

- `SQL`
- `Observation`
- `CloudKit`
- `Tagged`
- `Dependencies`
- `Test`

## Two devices that edit one field

With `SQLite CloudKit`, two devices that edit the same field of a row end with the same value: the one edited later, whatever the order in which the edits are sent and fetched.

- The rule holds per field, so edits of different fields of a row are both kept. A removal (`NULL`) is an edit like any other.
- A field keeps the time it was edited on its device. An edit that waits to be sent is not given a new time when it goes out.
- On equal times the value already on the server stays.
- The times are the wall clocks of the devices. A device whose clock is ahead wins over one edited after it.

## The C library

`SQLite Handle C Library Shims` is the SQLite that `SQLite Handle`, and `SQLite` over it, run on. A program that also uses a C binding or C code of its own links this product, so that one process has one SQLite library. Swift imports it as `SQLite_Handle_C_Library_Shims`; a C target that depends on it includes `<sqlite3.h>`.

On Apple platforms it is the system's SQLite, with the version and compile options of that system. On every other platform it is SQLite 3.54.1, compiled by this package with these options:

- `SQLITE_ENABLE_FTS3`
- `SQLITE_ENABLE_FTS3_PARENTHESIS`
- `SQLITE_ENABLE_FTS4`
- `SQLITE_ENABLE_FTS5`
- `SQLITE_ENABLE_RTREE`
- `SQLITE_ENABLE_COLUMN_METADATA`
- `SQLITE_ENABLE_PREUPDATE_HOOK`
- `SQLITE_ENABLE_MATH_FUNCTIONS`
- `SQLITE_USE_URI=1`
- `SQLITE_OMIT_LOAD_EXTENSION`
- `HAVE_USLEEP=1`
- `SQLITE_DEFAULT_MEMSTATUS=0`

`sqlite3.h` declares the functions of the pre-update hook only where `SQLITE_ENABLE_PREUPDATE_HOOK` is defined, so C code that calls them defines it, or declares them itself on Apple platforms.

What differs from Apple's:

- Loading extensions is left out on purpose.
- The version: a system of Apple has the version it shipped with, which need not be 3.54.1.
- Every option not listed above has SQLite's default. Apple chooses its own options; `PRAGMA compile_options` on each platform says what that library has.

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### SQLite_Handle_Error

- `SQLite` (struct)
- `SQLite.Error` (struct)
- `SQLite.Error.Code` (struct)
- `SQLite.Error.Code.Constraint` (enum)

### SQLite_Handle

- `SQLite.Handle` (struct)
- `SQLite.Handle.Filename` (struct)
- `SQLite.Handle.Options` (struct)
- `SQLite.Statement` (struct)
- `SQLite.Statement.Columns` (struct)
- `SQLite.Statement.Options` (struct)
- `SQLite.Statement.Parameters` (struct)
- `SQLite.Statement.Row` (struct)
- `SQLite.Statement.Row.Kind` (enum)

### SQLite

- `SQLite.Canonical` (struct)
- `SQLite.Configuration` (struct)
- `SQLite.Configuration.Cache` (enum)
- `SQLite.Configuration.Checkpoint` (enum)
- `SQLite.Connection` (struct)
- `SQLite.Connection.Completion` (enum)
- `SQLite.Connection.Row` (struct)
- `SQLite.Database` (struct)
- `SQLite.Database.Connection` (typealias)
- `SQLite.Database.Opening` (struct)
- `SQLite.Database.Opening.Connection` (typealias)
- `SQLite.Error` (struct)
- `SQLite.Error.Code` (struct)
- `SQLite.Error.Code.Constraint` (enum)
- `SQLite.Fetch` (struct)
- `SQLite.Follow` (enum)
- `SQLite.Follow.Read` (struct)
- `SQLite.Follow.Read.Element` (typealias)
- `SQLite.Follow.Read.Failure` (typealias)
- `SQLite.Follow.Read.Iterator` (struct)
- `SQLite.Observed` (enum)
- `SQLite.Observed.All` (struct)
- `SQLite.Observed.One` (struct)
- `SQLite.Observed.Store` (class)
- `SQLite.Observed.Subscription` (struct)
- `SQLite.Request` (protocol)
- `SQLite.Scheduler` (struct)
- `SQLite.Transaction` (protocol)

### SQLite_CloudKit

- `SQLite.Sync` (enum)
- `SQLite.Sync.Identifier` (protocol)

### SQLite_Macros_Implementation

- `Plugin` (struct)
- `Plugin.Collation` (enum)
- `Plugin.Function` (enum)
- `Plugin.Isolation` (enum)
- `Plugin.Isolation.Main` (enum)

### SQLite_SQL

- `DatabaseCollation(_:)` (macro)
- `DatabaseFunction(_:as:isDeterministic:)` (macro)
- `DatabaseFunction(_:as:isDeterministic:)` (macro)
- `DatabaseFunction(_:as:isDeterministic:)` (macro)
- `DatabaseFunction(_:as:isDeterministic:)` (macro)
- `DatabaseFunction(_:as:isDeterministic:)` (macro)
- `DatabaseFunction(_:isDeterministic:)` (macro)
- `SQLite` (struct)
- `SQLite.Affinity` (struct)
- `SQLite.Affinity.Protocol` (protocol)
- `SQLite.Changes` (enum)
- `SQLite.Collation` (protocol)
- `SQLite.Duplicates` (enum)
- `SQLite.FTS5` (protocol)
- `SQLite.Function` (enum)
- `SQLite.Function.Aggregate` (protocol)
- `SQLite.Function.Protocol` (protocol)
- `SQLite.Function.Scalar` (protocol)
- `SQLite.Handling` (enum)
- `SQLite.Identifier` (enum)
- `SQLite.Identifier.Bytes` (struct)
- `SQLite.Identifier.Uppercased` (struct)
- `SQLite.Instant` (enum)
- `SQLite.Instant.Julian` (struct)
- `SQLite.Instant.Unix` (struct)
- `SQLite.JSON` (enum)
- `SQLite.JSON.Each` (struct)
- `SQLite.JSON.Each.Columns` (struct)
- `SQLite.JSON.Each.Columns.QueryValue` (typealias)
- `SQLite.JSON.Each.Definition` (typealias)
- `SQLite.JSON.Each.QueryOutput` (typealias)
- `SQLite.JSON.Each.Selection` (struct)
- `SQLite.JSON.Each.Selection.QueryValue` (typealias)
- `SQLite.JSON.Index` (enum)
- `SQLite.JSON.Path` (struct)
- `SQLite.JSON.Representation` (struct)
- `SQLite.JSON.Root` (enum)
- `SQLite.JSONB` (enum)
- `SQLite.JSONB.Each` (struct)
- `SQLite.JSONB.Each.Columns` (struct)
- `SQLite.JSONB.Each.Columns.QueryValue` (typealias)
- `SQLite.JSONB.Each.Definition` (typealias)
- `SQLite.JSONB.Each.QueryOutput` (typealias)
- `SQLite.JSONB.Each.Selection` (struct)
- `SQLite.JSONB.Each.Selection.QueryValue` (typealias)
- `SQLite.JSONB.Representation` (struct)
- `SQLite.Modifier` (struct)
- `SQLite.Modifier.Overflow` (enum)
- `SQLite.Modifier.Unit` (enum)
- `SQLite.Period` (enum)
- `SQLite.Plan` (struct)
- `SQLite.Pragma` (enum)
- `SQLite.Pragma.Check` (enum)
- `SQLite.Pragma.Check.Integrity` (enum)
- `SQLite.Pragma.Check.Quick` (enum)
- `SQLite.Pragma.Database` (enum)
- `SQLite.Pragma.Database.List` (struct)
- `SQLite.Pragma.Foreign` (enum)
- `SQLite.Pragma.Foreign.Key` (enum)
- `SQLite.Pragma.Foreign.Key.Action` (enum)
- `SQLite.Pragma.Foreign.Key.Check` (struct)
- `SQLite.Pragma.Foreign.Key.Deferral` (enum)
- `SQLite.Pragma.Foreign.Key.Enforcement` (enum)
- `SQLite.Pragma.Foreign.Key.List` (struct)
- `SQLite.Pragma.Index` (enum)
- `SQLite.Pragma.Index.List` (struct)
- `SQLite.Pragma.Journal` (enum)
- `SQLite.Pragma.Journal.Mode` (enum)
- `SQLite.Pragma.Setting` (enum)
- `SQLite.Pragma.Table` (enum)
- `SQLite.Pragma.Table.Info` (struct)
- `SQLite.Pragma.Version` (enum)
- `SQLite.Pragma.Version.Data` (enum)
- `SQLite.Pragma.Version.User` (enum)
- `SQLite.Schema` (struct)
- `SQLite.Search` (enum)
- `SQLite.Temporary` (enum)
- `SQLite.Temporary.Trigger` (struct)
- `SQLite.Temporary.Trigger.From` (typealias)
- `SQLite.Temporary.Trigger.Joins` (typealias)
- `SQLite.Temporary.Trigger.Operation` (struct)
- `SQLite.Temporary.Trigger.Operation.New` (typealias)
- `SQLite.Temporary.Trigger.Operation.Old` (typealias)
- `SQLite.Temporary.Trigger.Operation.QueryValue` (typealias)
- `SQLite.Temporary.Trigger.QueryValue` (typealias)
- `SQLite.Temporary.View` (struct)
- `SQLite.Temporary.View.From` (typealias)
- `SQLite.Temporary.View.QueryValue` (typealias)

## Notice

This repository is derived from [pointfreeco/sqlite-data](https://github.com/pointfreeco/sqlite-data).

That work is under the MIT License:

```
MIT License

Copyright (c) 2025 Point-Free, Inc.

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```
