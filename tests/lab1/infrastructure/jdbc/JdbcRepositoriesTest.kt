package lab1.infrastructure.jdbc

import java.nio.file.Path
import java.sql.DriverManager
import java.sql.SQLException
import lab1.domain.model.Action
import lab1.domain.model.ResourcePath
import lab1.domain.service.PermissionResolver
import org.h2.tools.RunScript
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Assertions.assertThrows
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.BeforeEach
import org.junit.jupiter.api.Test
import org.junit.jupiter.api.io.TempDir

class JdbcRepositoriesTest {
    @TempDir
    lateinit var directory: Path

    private lateinit var databasePath: Path

    @BeforeEach
    fun initializeDatabase() {
        databasePath = directory.resolve("access")
        RunScript.execute(
            "jdbc:h2:file:$databasePath",
            "sa",
            "",
            "scripts/init.sql",
            Charsets.UTF_8,
            false
        )
    }

    @Test
    fun `finds the existing user only by the exact login`() {
        JdbcReadSession(H2File(databasePath.toString())::connect).use { session ->
            val users = JdbcUserRepository(session)

            assertEquals("alice", users.findByLogin("alice")?.login)
            assertNull(users.findByLogin("Alice"))
            assertNull(users.findByLogin("missing"))
        }
    }

    @Test
    fun `reads resource limits and grants from root to leaf`() {
        JdbcReadSession(H2File(databasePath.toString())::connect).use { session ->
            val resources = JdbcResourceRepository(session)
            val path = requireNotNull(ResourcePath.parse("A.B.C"))
            val chain = requireNotNull(resources.findChain(path))
            val alice = PermissionResolver.resolve("alice", chain)
            val bob = PermissionResolver.resolve("bob", chain)

            assertEquals(listOf(100, 50, 10), chain.map { it.maxVolume })
            assertTrue(alice.allows(Action.EXECUTE))
            assertTrue(bob.allows(Action.READ))
            assertFalse(bob.allows(Action.EXECUTE))
        }
    }

    @Test
    fun `returns no chain when the requested leaf is missing`() {
        JdbcReadSession(H2File(databasePath.toString())::connect).use { session ->
            val path = requireNotNull(ResourcePath.parse("A.B.X"))

            assertNull(JdbcResourceRepository(session).findChain(path))
        }
    }

    @Test
    fun `database rejects a resource assigned to a different parent`() {
        DriverManager.getConnection("jdbc:h2:file:$databasePath", "sa", "").use { connection ->
            connection.createStatement().use { statement ->
                assertThrows(SQLException::class.java) {
                    statement.executeUpdate(
                        "INSERT INTO access_resource (resource_path, parent_path, max_volume) VALUES ('A.X', 'D', 1)"
                    )
                }
            }
        }
    }
}
