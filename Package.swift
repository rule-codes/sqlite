// swift-tools-version: 6.4

import CompilerPluginSupport
import PackageDescription

let package = Package(
    name: "sqlite",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "SQLite Handle", targets: ["SQLite Handle"]),
        .library(name: "SQLite Handle Error", targets: ["SQLite Handle Error"]),
        .library(name: "SQLite Handle Dialect", targets: ["SQLite Handle Dialect"]),
        .library(name: "SQLite Handle C Library Shims", targets: ["SQLite Handle C Library Shims"]),
        .library(name: "SQLite SQL", targets: ["SQLite SQL"]),
        .library(name: "SQLite", targets: ["SQLite"]),
        .library(name: "SQLite Rebuild", targets: ["SQLite Rebuild"]),
        .library(name: "SQLite Dependency", targets: ["SQLite Dependency"]),
        .library(name: "SQLite File System Integration", targets: ["SQLite File System Integration"]),
        .library(name: "SQLite SwiftUI", targets: ["SQLite SwiftUI"]),
        .library(name: "SQLite Rekeying", targets: ["SQLite Rekeying"]),
        .library(name: "SQLite CloudKit", targets: ["SQLite CloudKit"]),
        .library(name: "SQLite CloudKit UIKit", targets: ["SQLite CloudKit UIKit"]),
        .library(name: "SQLite CloudKit Test Support", targets: ["SQLite CloudKit Test Support"]),
        .library(name: "SQLite Test Support", targets: ["SQLite Test Support"]),
        .library(name: "SQLite Test", targets: ["SQLite Test"]),
    ],
    traits: [
        .trait(name: "SQL", description: "The statements, the database and everything over them; without it the package is SQLite's C library and its handle"),
        .trait(name: "Observation", description: "Observed fetches"),
        .trait(name: "CloudKit", description: "CloudKit synchronization", enabledTraits: ["Observation"]),
        .trait(name: "Tagged", description: "SQLite conformances for Tagged"),
        .trait(name: "Dependencies", description: "The ambient database as a dependency value"),
        .trait(name: "Test", description: "SQLite Test: the snapshot strategies of the rows a statement returns in a database, over the package snapshot"),
    ],
    dependencies: [
        .package(
            url: "https://github.com/rule-codes/sql",
            branch: "main",
            traits: [.trait(name: "Tagged", condition: .when(traits: ["Tagged"]))]
        ),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/ordinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/order", branch: "main"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
        .package(url: "https://github.com/rule-codes/iso-9075-11", branch: "main"),
        .package(url: "https://github.com/rule-codes/iso-9075-2", branch: "main"),
        .package(url: "https://github.com/rule-codes/iso-9075-3", branch: "main", traits: ["Interface"]),
        .package(url: "https://github.com/rule-codes/thread", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-9562", branch: "main"),
        .package(url: "https://github.com/rule-codes/nist-fips-180", branch: "main"),
        .package(url: "https://github.com/rule-codes/graph", branch: "main", traits: ["Algorithms"]),
        .package(url: "https://github.com/rule-codes/index", branch: "main"),
        .package(url: "https://github.com/swiftlang/swift-syntax.git", "604.0.0"..<"605.0.0"),
        .package(url: "https://github.com/rule-codes/path", branch: "main"),
        .package(url: "https://github.com/rule-codes/file-system", branch: "main"),
        .package(url: "https://github.com/rule-codes/json", branch: "main"),
        .package(url: "https://github.com/rule-codes/tagged", branch: "main"),
        .package(url: "https://github.com/rule-codes/time", branch: "main"),
        .package(url: "https://github.com/rule-codes/dependency", branch: "main"),
        .package(url: "https://github.com/rule-codes/test", branch: "main"),
        .package(url: "https://github.com/rule-codes/test-runner", branch: "main", traits: ["SwiftSyntax"]),
        .package(url: "https://github.com/rule-codes/snapshot", branch: "main"),
    ],
    targets: [
        // SQLite's name and its error.
        .target(name: "SQLite Handle Error"),
        // SQLite as a dialect of SQL: how a statement is written for it.
        .target(
            name: "SQLite Handle Dialect",
            dependencies: [
                .target(name: "SQLite Handle Error"),
                .product(name: "ISO 9075-2", package: "iso-9075-2", condition: .when(traits: ["SQL"])),
            ]
        ),
        // A connection and its prepared statements over the C library, and nothing else: no hook, pragma or setting.
        .target(
            name: "SQLite Handle",
            dependencies: [
                .target(name: "SQLite Handle Error"),
                .target(name: "SQLite Handle C Library Shims"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Ordinal", package: "ordinal"),
            ]
        ),
        // SQLite's C library. Apple platforms use the system's SQLite; elsewhere the target compiles the amalgamation of
        // SQLite 3.54.1 in Sources/SQLite Handle C Library Shims/sqlite (sqlite.org, sqlite-amalgamation-3540100.zip, SHA3-256
        // 92281c86e2957f9b9305890f9ac04204caa7b677cc868dc326d942689df28e30). The README states every option.
        .target(
            name: "SQLite Handle C Library Shims",
            exclude: ["sqlite/sqlite3.c"],
            cSettings: [
                .define("SQLITE_ENABLE_FTS3"),
                .define("SQLITE_ENABLE_FTS3_PARENTHESIS"),
                .define("SQLITE_ENABLE_FTS4"),
                .define("SQLITE_ENABLE_FTS5"),
                .define("SQLITE_ENABLE_RTREE"),
                .define("SQLITE_ENABLE_COLUMN_METADATA"),
                .define("SQLITE_ENABLE_PREUPDATE_HOOK"),
                .define("SQLITE_ENABLE_MATH_FUNCTIONS"),
                .define("SQLITE_USE_URI", to: "1"),
                .define("SQLITE_OMIT_LOAD_EXTENSION"),
                .define("HAVE_USLEEP", to: "1"),
                .define("SQLITE_DEFAULT_MEMSTATUS", to: "0"),
            ],
            linkerSettings: [
                .linkedLibrary("sqlite3", .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .macCatalyst])),
                // The math functions of the compiled copy call the C math library.
                .linkedLibrary("m", .when(platforms: [.linux, .android])),
            ]
        ),
        // SQLite's dialect as statements and expressions: functions, FTS5, JSON, dates, pragmas, triggers, views and the
        // schema table. It runs nothing, so a target that depends on it alone can build every statement and execute none.
        .target(
            name: "SQLite SQL",
            dependencies: [
                .target(name: "SQLite Handle Error"),
                .target(name: "SQLite Handle Dialect"),
                .target(name: "SQLite Macros Implementation"),
                .product(name: "SQL", package: "sql", condition: .when(traits: ["SQL"])),
                .product(name: "SQL Macros", package: "sql", condition: .when(traits: ["SQL"])),
                .product(name: "ISO 9075-2", package: "iso-9075-2", condition: .when(traits: ["SQL"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["SQL"])),
                .product(name: "Order", package: "order", condition: .when(traits: ["SQL"])),
                .product(name: "Time", package: "time", condition: .when(traits: ["SQL"])),
                .product(name: "IETF RFC 9562", package: "ietf-rfc-9562", condition: .when(traits: ["SQL"])),
                .product(name: "Tagged", package: "tagged", condition: .when(traits: ["SQL"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["SQL"])),
                .product(name: "JSON Standard Library Integration", package: "json", condition: .when(traits: ["SQL"])),
            ]
        ),
        // The calls Swift cannot make of SQLite. No logic.
        .target(
            name: "SQLite Shims",
            dependencies: [
                .target(name: "SQLite Handle C Library Shims")
            ]
        ),
        // The database: connections, execution and the writer and reader actors, over the driver in Sources/SQLite/Driver.
        .target(
            name: "SQLite",
            dependencies: [
                .target(name: "SQLite SQL"),
                .target(name: "SQLite Handle Error"),
                .target(name: "SQLite Handle"),
                .target(name: "SQLite Shims"),
                .product(name: "Standard Library Extensions", package: "standard-library-extensions", condition: .when(traits: ["SQL"])),
                .product(name: "Thread", package: "thread", condition: .when(traits: ["SQL"])),
                .product(name: "Path", package: "path", condition: .when(traits: ["SQL"])),
                .product(name: "SQL", package: "sql", condition: .when(traits: ["SQL"])),
                .product(name: "ISO 9075-2", package: "iso-9075-2", condition: .when(traits: ["SQL"])),
                .product(name: "ISO 9075-3", package: "iso-9075-3", condition: .when(traits: ["SQL"])),
                .product(name: "ISO 9075-11", package: "iso-9075-11", condition: .when(traits: ["SQL"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["SQL"])),
                .product(name: "Order", package: "order", condition: .when(traits: ["SQL"])),
                .product(name: "Time", package: "time", condition: .when(traits: ["SQL"])),
                .product(name: "IETF RFC 9562", package: "ietf-rfc-9562", condition: .when(traits: ["SQL"])),
            ]
        ),
        // A table's definition changed by building the table again, its rows, indexes and triggers kept.
        .target(
            name: "SQLite Rebuild",
            dependencies: [
                .target(name: "SQLite"),
                .target(name: "SQLite SQL"),
                .target(name: "SQLite Handle Error"),
                .product(name: "SQL", package: "sql", condition: .when(traits: ["SQL"])),
                .product(name: "ISO 9075-2", package: "iso-9075-2", condition: .when(traits: ["SQL"])),
                .product(name: "ISO 9075-3", package: "iso-9075-3", condition: .when(traits: ["SQL"])),
                .product(name: "Ordinal", package: "ordinal", condition: .when(traits: ["SQL"])),
            ]
        ),
        // The ambient database: `Dependency.Values.defaultDatabase`, and the observed fetches that read it.
        .target(
            name: "SQLite Dependency",
            dependencies: [
                .target(name: "SQLite"),
                .target(name: "SQLite SQL"),
                .product(name: "SQL", package: "sql", condition: .when(traits: ["Dependencies"])),
                .product(name: "ISO 9075-3", package: "iso-9075-3", condition: .when(traits: ["Dependencies"])),
                .product(name: "Dependency", package: "dependency", condition: .when(traits: ["Dependencies"])),
            ]
        ),
        // An app's store: one file in the app's support folder, opened and migrated in one call.
        .target(
            name: "SQLite File System Integration",
            dependencies: [
                .target(name: "SQLite"),
                .target(name: "SQLite SQL"),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["SQL"])),
                .product(name: "SQL", package: "sql", condition: .when(traits: ["SQL"])),
                .product(name: "SQL Migrations", package: "sql", condition: .when(traits: ["SQL"])),
            ]
        ),
        // The database's observed fetches in SwiftUI: a change delivered inside an animation.
        .target(
            name: "SQLite SwiftUI",
            dependencies: [
                .target(name: "SQLite"),
                .target(name: "SQLite SQL"),
                .product(name: "ISO 9075-3", package: "iso-9075-3", condition: .when(traits: ["SQL"])),
            ]
        ),
        .target(
            name: "SQLite Rekeying",
            dependencies: [
                .target(name: "SQLite Handle Error"),
                .target(name: "SQLite"),
                .target(name: "SQLite Rebuild"),
                .target(name: "SQLite SQL"),
                .product(name: "SQL", package: "sql", condition: .when(traits: ["SQL"])),
                .product(name: "SQL Macros", package: "sql", condition: .when(traits: ["SQL"])),
                .product(name: "ISO 9075-2", package: "iso-9075-2", condition: .when(traits: ["SQL"])),
                .product(name: "ISO 9075-3", package: "iso-9075-3", condition: .when(traits: ["SQL"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["SQL"])),
                .product(name: "IETF RFC 9562", package: "ietf-rfc-9562", condition: .when(traits: ["SQL"])),
                .product(name: "NIST FIPS 180", package: "nist-fips-180", condition: .when(traits: ["SQL"])),
            ],
            path: "Sources/SQLite Rekeying"
        ),
        .target(
            name: "SQLite CloudKit",
            dependencies: [
                .target(name: "SQLite"),
                .target(name: "SQLite SQL"),
                .product(name: "SQL", package: "sql", condition: .when(traits: ["CloudKit"])),
                .product(name: "SQL Macros", package: "sql", condition: .when(traits: ["CloudKit"])),
                .product(name: "SQL Migrations", package: "sql", condition: .when(traits: ["CloudKit"])),
                .product(name: "ISO 9075-3", package: "iso-9075-3", condition: .when(traits: ["CloudKit"])),
                .product(name: "Path", package: "path", condition: .when(traits: ["CloudKit"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["CloudKit"])),
                .product(name: "Time", package: "time", condition: .when(traits: ["CloudKit"])),
                .product(name: "Time Foundation Integration", package: "time", condition: .when(traits: ["CloudKit"])),
                .product(name: "IETF RFC 9562", package: "ietf-rfc-9562", condition: .when(traits: ["CloudKit"])),
                .product(name: "Graph", package: "graph", condition: .when(traits: ["CloudKit"])),
                .product(name: "Index", package: "index", condition: .when(traits: ["CloudKit"])),
                .product(name: "Tagged", package: "tagged", condition: .when(traits: ["CloudKit"])),
            ],
            path: "Sources/SQLite CloudKit"
        ),
        .target(
            name: "SQLite CloudKit UIKit",
            dependencies: [
                .target(name: "SQLite CloudKit"),
                .target(name: "SQLite SQL"),
            ],
            path: "Sources/SQLite CloudKit UIKit"
        ),
        .target(
            name: "SQLite CloudKit Test Support",
            dependencies: [
                .target(name: "SQLite CloudKit"),
                .target(name: "SQLite"),
                .target(name: "SQLite SQL"),
            ],
            path: "Sources/SQLite CloudKit Test Support"
        ),
        .macro(
            name: "SQLite Macros Implementation",
            dependencies: [
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax", condition: .when(traits: ["SQL"])),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax", condition: .when(traits: ["SQL"])),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["SQL"])),
                .product(name: "SwiftSyntaxBuilder", package: "swift-syntax", condition: .when(traits: ["SQL"])),
                .product(name: "SwiftDiagnostics", package: "swift-syntax", condition: .when(traits: ["SQL"])),
            ]
        ),
        .target(
            name: "SQLite Test Support",
            dependencies: [
                .target(name: "SQLite"),
                .target(name: "SQLite SQL"),
            ]
        ),
        .target(
            name: "SQLite Test",
            dependencies: [
                .target(name: "SQLite"),
                .target(name: "SQLite SQL"),
                .product(name: "SQL", package: "sql", condition: .when(traits: ["SQL"])),
                .product(name: "SQL Test", package: "sql", condition: .when(traits: ["SQL"])),
                .product(name: "ISO 9075-3", package: "iso-9075-3", condition: .when(traits: ["SQL"])),
                .product(name: "Snapshot", package: "snapshot", condition: .when(traits: ["SQL"])),
            ]
        ),
        // Not a product: it prints the driver's fixed costs, each as two variants in one run.
        .executableTarget(
            name: "SQLite Benchmark",
            dependencies: [
                .target(name: "SQLite"),
                .target(name: "SQLite SQL"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["SQL"])),
                .product(name: "Path", package: "path", condition: .when(traits: ["SQL"])),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["SQL"])),
                .product(name: "SQL", package: "sql", condition: .when(traits: ["SQL"])),
                .product(name: "ISO 9075-3", package: "iso-9075-3", condition: .when(traits: ["SQL"])),
                .product(name: "Thread", package: "thread", condition: .when(traits: ["SQL"])),
            ],
            path: "Sources/SQLite Benchmark"
        ),
        .testTarget(
            name: "SQLite Handle Tests",
            dependencies: [
                .target(name: "SQLite Handle"),
                .target(name: "SQLite Handle Error"),
                .target(name: "SQLite Handle C Library Shims"),
            ],
            swiftSettings: [
                .treatAllWarnings(as: .error)
            ]
        ),
        .testTarget(
            name: "SQLite Handle C Library Shims Tests",
            dependencies: [
                .target(name: "SQLite Handle C Library Shims")
            ]
        ),
        .testTarget(
            name: "SQLite Tests",
            dependencies: [
                .target(name: "SQLite"),
                .target(name: "SQLite Rebuild"),
                .target(name: "SQLite SQL"),
                .target(name: "SQLite SwiftUI"),
                .target(name: "SQLite Dependency", condition: .when(traits: ["Dependencies"])),
                .target(name: "SQLite CloudKit", condition: .when(traits: ["CloudKit"])),
                .target(name: "SQLite CloudKit Test Support", condition: .when(traits: ["CloudKit"])),
                .product(name: "SQL", package: "sql", condition: .when(traits: ["SQL"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["SQL"])),
                .product(name: "Path", package: "path", condition: .when(traits: ["SQL"])),
                .target(name: "SQLite Test Support"),
                .target(name: "SQLite Test"),
                .product(name: "SQL Macros", package: "sql", condition: .when(traits: ["SQL"])),
                .product(name: "SQL Migrations", package: "sql", condition: .when(traits: ["SQL"])),
                .product(name: "SQL Test Support", package: "sql", condition: .when(traits: ["SQL"])),
                .product(name: "SQL Test", package: "sql", condition: .when(traits: ["SQL"])),
                .product(name: "ISO 9075-3", package: "iso-9075-3", condition: .when(traits: ["SQL"])),
                .product(name: "Dependency", package: "dependency", condition: .when(traits: ["Dependencies"])),
                .product(name: "Tagged", package: "tagged", condition: .when(traits: ["Tagged"])),
                .product(name: "Test Runner Inline Snapshot", package: "test-runner", condition: .when(traits: ["SQL"])),
                .product(name: "Test Runner Apple Testing Bridge", package: "test-runner", condition: .when(traits: ["SQL"])),
            ],
            swiftSettings: [
                .treatAllWarnings(as: .error)
            ]
        ),
        .testTarget(
            name: "SQLite Rekeying Tests",
            dependencies: [
                .target(name: "SQLite"),
                .target(name: "SQLite SQL"),
                .target(name: "SQLite Rebuild"),
                .target(name: "SQLite Rekeying"),
                .target(name: "SQLite Test Support"),
                .target(name: "SQLite Test"),
                .product(name: "SQL", package: "sql", condition: .when(traits: ["SQL"])),
                .product(name: "SQL Macros", package: "sql", condition: .when(traits: ["SQL"])),
                .product(name: "SQL Test", package: "sql", condition: .when(traits: ["SQL"])),
                .product(name: "ISO 9075-3", package: "iso-9075-3", condition: .when(traits: ["SQL"])),
                .product(name: "IETF RFC 9562", package: "ietf-rfc-9562", condition: .when(traits: ["SQL"])),
                .product(name: "Snapshot", package: "snapshot", condition: .when(traits: ["SQL"])),
                .product(name: "Test Runner Inline Snapshot", package: "test-runner", condition: .when(traits: ["SQL"])),
            ],
            swiftSettings: [
                .treatAllWarnings(as: .error)
            ]
        ),
        .testTarget(
            name: "SQLite CloudKit Tests",
            dependencies: [
                .product(name: "SQL Foundation Integration", package: "sql", condition: .when(traits: ["CloudKit"])),
                .target(name: "SQLite"),
                .target(name: "SQLite SQL"),
                .product(name: "Path", package: "path", condition: .when(traits: ["SQL"])),
                .target(name: "SQLite CloudKit"),
                .target(name: "SQLite CloudKit Test Support"),
                .target(name: "SQLite Test Support"),
                .target(name: "SQLite Test"),
                .product(name: "SQL Macros", package: "sql", condition: .when(traits: ["SQL"])),
                .product(name: "Test Runner Inline Snapshot", package: "test-runner", condition: .when(traits: ["SQL"])),
                .product(name: "Test", package: "test", condition: .when(traits: ["CloudKit"])),
                .product(name: "Snapshot", package: "snapshot", condition: .when(traits: ["SQL"])),
                .product(name: "Time", package: "time", condition: .when(traits: ["CloudKit"])),
            ],
            swiftSettings: [
                .treatAllWarnings(as: .error)
            ]
        ),
        .testTarget(
            name: "SQLite File System Integration Tests",
            dependencies: [
                .target(name: "SQLite"),
                .target(name: "SQLite SQL"),
                .target(name: "SQLite File System Integration"),
                .target(name: "SQLite Test Support"),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["SQL"])),
                .product(name: "SQL", package: "sql", condition: .when(traits: ["SQL"])),
                .product(name: "SQL Migrations", package: "sql", condition: .when(traits: ["SQL"])),
                .product(name: "ISO 9075-3", package: "iso-9075-3", condition: .when(traits: ["SQL"])),
            ],
            swiftSettings: [
                .treatAllWarnings(as: .error)
            ]
        ),
        .testTarget(
            name: "SQLite Macros Implementation Tests",
            dependencies: [
                .target(name: "SQLite Macros Implementation"),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["SQL"])),
                .product(name: "SwiftSyntaxBuilder", package: "swift-syntax", condition: .when(traits: ["SQL"])),
                .product(name: "SwiftSyntaxMacroExpansion", package: "swift-syntax", condition: .when(traits: ["SQL"])),
                .product(name: "SwiftSyntaxMacrosGenericTestSupport", package: "swift-syntax", condition: .when(traits: ["SQL"])),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}

// rule-codes/toolchain-issues#104: in SQLite CloudKit the compiler reports a package import as
// unused where a macro expansion or a package declaration uses it. Until that issue closes, that
// one diagnostic stays a warning in that target; this block goes when the issue closes.
for target in package.targets where target.name == "SQLite CloudKit" {
    target.swiftSettings = (target.swiftSettings ?? []) + [.treatWarning("UnusedImportAccess", as: .warning)]
}
