#if CloudKit && canImport(CloudKit)
    import CloudKit
    import Foundation
    import Path
    import IETF_RFC_4122
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_CloudKit
    @_spi(Testing) import SQLite_CloudKit_Test_Support
    import Testing
    import Tests_Inline_Snapshot

    extension SQLite.Sync.Engine {
        @MainActor
        @Suite(.timeLimit(.minutes(5))) struct Validation {
            @Table("invalid:table")
            struct Malformed {
                let id: IETF.RFC.`4122`.UUID
            }

            @Table("childs") struct Child: Identifiable {
                let id: Int
                var parentID: Parent.ID
            }

            @Table("parents") struct Parent: Identifiable {
                let id: Int
            }

            @Table("modelWithUniqueColumns") struct Uniqued {
                let id: Int
                let uniqueValue: Int
            }

            @Table("recursiveTables") struct Recursive: Identifiable {
                let id: Int
                let parentID: Recursive.ID?
            }

            @Test func `rejects a table name containing a colon`() async throws {
                let error = try #require(
                    await #expect(throws: (any Swift.Error).self) {
                        let database = try SQLite.Database()
                        _ = try await SQLite.Sync.Engine(
                            container: SQLite.Sync.Engine.Mock.Container(
                                containerIdentifier: "deadbeef",
                                privateCloudDatabase: SQLite.Sync.Engine.Mock.Database(databaseScope: .private),
                                sharedCloudDatabase: SQLite.Sync.Engine.Mock.Database(databaseScope: .shared)
                            ),
                            userDatabase: UserDatabase(database: database),
                            tables: Malformed.self
                        )
                    }
                )
                await snapshot(as: .state) {
                    error
                } matches: {
                    #"""
                    .schema(Error(
                      reason: .invalidTableName("invalid:table"),
                      debugDescription: "Table name contains invalid character \':\'"
                    ))
                    """#
                }
            }

            @Test func `rejects a foreign key with no action on delete`() async throws {
                let error = try #require(
                    await #expect(throws: (any Swift.Error).self) {
                        let database = try SQLite.Database()
                        try await database.write { db in
                            try #sql(
                                """
                                CREATE TABLE "parents" (
                                  "id" INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL
                                ) STRICT
                                """
                            )
                            .execute(db)
                            try #sql(
                                """
                                CREATE TABLE "childs" (
                                  "id" INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
                                  "parentID" INTEGER REFERENCES "parents"("id") ON DELETE NO ACTION
                                ) STRICT
                                """
                            )
                            .execute(db)
                        }
                        _ = try await SQLite.Sync.Engine(
                            container: SQLite.Sync.Engine.Mock.Container(
                                containerIdentifier: "deadbeef",
                                privateCloudDatabase: SQLite.Sync.Engine.Mock.Database(databaseScope: .private),
                                sharedCloudDatabase: SQLite.Sync.Engine.Mock.Database(databaseScope: .shared)
                            ),
                            userDatabase: UserDatabase(database: database),
                            tables: Child.self,
                            Parent.self
                        )
                    }
                )
                await snapshot(as: .state) {
                    error
                } matches: {
                    #"""
                    .schema(Error(
                      reason: .invalidForeignKeyAction(ForeignKey(
                        table: "parents",
                        from: "parentID",
                        to: "id",
                        onUpdate: .noAction,
                        onDelete: .noAction,
                        isNotNull: false
                      )),
                      debugDescription: "Foreign key \"childs\".\"parentID\" action not supported. Must be \'CASCADE\', \'SET DEFAULT\' or \'SET NULL\'."
                    ))
                    """#
                }
            }

            @Test func `rejects a foreign key that restricts deletes`() async throws {
                let error = try #require(
                    await #expect(throws: (any Swift.Error).self) {
                        let database = try SQLite.Database()
                        try await database.write { db in
                            try #sql(
                                """
                                CREATE TABLE "parents" (
                                  "id" INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL
                                ) STRICT
                                """
                            )
                            .execute(db)
                            try #sql(
                                """
                                CREATE TABLE "childs" (
                                  "id" INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
                                  "parentID" INTEGER REFERENCES "parents"("id") ON DELETE RESTRICT
                                ) STRICT
                                """
                            )
                            .execute(db)
                        }
                        _ = try await SQLite.Sync.Engine(
                            container: SQLite.Sync.Engine.Mock.Container(
                                containerIdentifier: "deadbeef",
                                privateCloudDatabase: SQLite.Sync.Engine.Mock.Database(databaseScope: .private),
                                sharedCloudDatabase: SQLite.Sync.Engine.Mock.Database(databaseScope: .shared)
                            ),
                            userDatabase: UserDatabase(database: database),
                            tables: Parent.self,
                            Child.self
                        )
                    }
                )
                await snapshot(as: .state) {
                    error
                } matches: {
                    #"""
                    .schema(Error(
                      reason: .invalidForeignKeyAction(ForeignKey(
                        table: "parents",
                        from: "parentID",
                        to: "id",
                        onUpdate: .noAction,
                        onDelete: .restrict,
                        isNotNull: false
                      )),
                      debugDescription: "Foreign key \"childs\".\"parentID\" action not supported. Must be \'CASCADE\', \'SET DEFAULT\' or \'SET NULL\'."
                    ))
                    """#
                }
            }

            @Test func `rejects a foreign key to a table that is not synchronized`() async throws {
                let error = try #require(
                    await #expect(throws: (any Swift.Error).self) {
                        let database = try SQLite.Database()
                        try await database.write { db in
                            try #sql(
                                """
                                CREATE TABLE "parents" (
                                  "id" INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL
                                ) STRICT
                                """
                            )
                            .execute(db)
                            try #sql(
                                """
                                CREATE TABLE "childs" (
                                  "id" INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
                                  "parentID" INTEGER REFERENCES "parents"("id") ON DELETE CASCADE
                                ) STRICT
                                """
                            )
                            .execute(db)
                        }
                        _ = try await SQLite.Sync.Engine(
                            container: SQLite.Sync.Engine.Mock.Container(
                                containerIdentifier: "deadbeef",
                                privateCloudDatabase: SQLite.Sync.Engine.Mock.Database(databaseScope: .private),
                                sharedCloudDatabase: SQLite.Sync.Engine.Mock.Database(databaseScope: .shared)
                            ),
                            userDatabase: UserDatabase(database: database),
                            tables: Child.self
                        )
                    }
                )
                await snapshot(as: .state) {
                    error
                } matches: {
                    #"""
                    .schema(Error(
                      reason: .invalidForeignKey(ForeignKey(
                        table: "parents",
                        from: "parentID",
                        to: "id",
                        onUpdate: .noAction,
                        onDelete: .cascade,
                        isNotNull: false
                      )),
                      debugDescription: "Foreign key \"childs\".\"parentID\" references table \"parents\" that is not synchronized. Update \'SQLite.Sync.Engine.init\' to synchronize \"parents\"."
                    ))
                    """#
                }
            }

            @Test func `does not validate triggers on tables that are not synchronized`() async throws {
                let database = try SQLite.Database(
                    path: try Path::Path(
                        validating: URL.temporaryDirectory
                            .appending(path: "\(ProcessInfo.processInfo.globallyUniqueString).sqlite")
                            .path()
                    )
                )
                try await database.write { db in
                    try #sql(
                        """
                        CREATE TABLE "remindersLists" (
                          "id" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (uuid()),
                          "title" TEXT NOT NULL DEFAULT ''
                        ) STRICT
                        """
                    )
                    .execute(db)
                    try #sql(
                        """
                        CREATE TRIGGER "non_temporary_trigger"
                        AFTER UPDATE ON "remindersLists"
                        FOR EACH ROW BEGIN
                          SELECT 1;
                        END
                        """
                    )
                    .execute(db)
                    try #sql(
                        """
                        CREATE TEMPORARY TRIGGER "temporary_trigger"
                        AFTER UPDATE ON "remindersLists"
                        FOR EACH ROW BEGIN
                          SELECT 1;
                        END
                        """
                    )
                    .execute(db)
                }
                _ = try await SQLite.Sync.Engine(
                    container: SQLite.Sync.Engine.Mock.Container(
                        containerIdentifier: "deadbeef",
                        privateCloudDatabase: SQLite.Sync.Engine.Mock.Database(databaseScope: .private),
                        sharedCloudDatabase: SQLite.Sync.Engine.Mock.Database(databaseScope: .shared)
                    ),
                    userDatabase: UserDatabase(database: database),
                    tables: SQLite.Sync.Registry()
                )
            }

            @Test func `rejects a uniqueness constraint on a synchronized table`() async throws {
                let error = try #require(
                    await #expect(throws: (any Swift.Error).self) {
                        let database = try SQLite.Database()
                        try await database.write { db in
                            try #sql(
                                """
                                CREATE TABLE "modelWithUniqueColumns" (
                                  "id" INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
                                  "uniqueValue" INTEGER NOT NULL,
                                  UNIQUE("uniqueValue")
                                ) STRICT
                                """
                            )
                            .execute(db)
                        }
                        _ = try await SQLite.Sync.Engine(
                            container: SQLite.Sync.Engine.Mock.Container(
                                containerIdentifier: "deadbeef",
                                privateCloudDatabase: SQLite.Sync.Engine.Mock.Database(databaseScope: .private),
                                sharedCloudDatabase: SQLite.Sync.Engine.Mock.Database(databaseScope: .shared)
                            ),
                            userDatabase: UserDatabase(database: database),
                            tables: Uniqued.self
                        )
                    }
                )
                await snapshot(as: .state) {
                    error
                } matches: {
                    """
                    .schema(Error(
                      reason: .uniquenessConstraint,
                      debugDescription: "Uniqueness constraints are not supported for synchronized tables."
                    ))
                    """
                }
            }

            @Test func `rejects a table that references itself`() async throws {
                let error = try #require(
                    await #expect(throws: (any Swift.Error).self) {
                        let database = try SQLite.Database()
                        try await database.write { db in
                            try #sql(
                                """
                                CREATE TABLE "recursiveTables" (
                                  "id" INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
                                  "parentID" INTEGER REFERENCES "recursiveTables"("id")
                                ) STRICT
                                """
                            )
                            .execute(db)
                        }
                        _ = try await SQLite.Sync.Engine(
                            container: SQLite.Sync.Engine.Mock.Container(
                                containerIdentifier: "deadbeef",
                                privateCloudDatabase: SQLite.Sync.Engine.Mock.Database(databaseScope: .private),
                                sharedCloudDatabase: SQLite.Sync.Engine.Mock.Database(databaseScope: .shared)
                            ),
                            userDatabase: UserDatabase(database: database),
                            tables: Recursive.self
                        )
                    }
                )
                await snapshot(as: .state) {
                    error
                } matches: {
                    """
                    .schema(Error(
                      reason: .cycleDetected,
                      debugDescription: "Cycles are not currently permitted in schemas, e.g. a table that references itself."
                    ))
                    """
                }
            }
        }
    }
#endif
