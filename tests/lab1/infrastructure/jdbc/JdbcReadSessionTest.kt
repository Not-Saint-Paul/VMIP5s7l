package lab1.infrastructure.jdbc

import java.sql.Connection
import java.sql.DriverManager
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

class JdbcReadSessionTest {
    @Test
    fun `opens on the first query and closes the shared connection with the session`() {
        var opens = 0
        lateinit var connection: Connection
        val session = JdbcReadSession {
            opens += 1
            connection = DriverManager.getConnection("jdbc:h2:mem:", "sa", "")
            connection.createStatement().use { statement ->
                statement.execute("CREATE TABLE app_user (login VARCHAR PRIMARY KEY, salt_hex VARCHAR, password_hash_hex VARCHAR)")
            }
            connection
        }

        session.use {
            assertEquals(0, opens)
            val users = JdbcUserRepository(it)
            assertNull(users.findByLogin("alice"))
            assertNull(users.findByLogin("bob"))
        }
        assertEquals(1, opens)
        assertTrue(connection.isClosed)
    }
}
