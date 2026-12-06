require('dotenv').config();
const { Pool } = require('pg');

// Credentials come only from environment variables (.env, which is git-ignored).
const pool = new Pool();

// Tests can route every query through one client that is rolled back at the end,
// so test data never reaches the database. Never set in normal runs.
let testClient = null;
function useTestClient(client) { testClient = client; }

function query(text, params) {
  return (testClient || pool).query(text, params);
}

// Runs fn(client) inside one transaction with app.user_id set, so the database
// history tables record which officer did the action. Nothing is kept between requests.
async function withUser(userId, fn) {
  if (testClient) {
    await testClient.query('SAVEPOINT req');
    try {
      await testClient.query("SELECT set_config('app.user_id', $1, true)", [userId]);
      const result = await fn(testClient);
      await testClient.query('RELEASE SAVEPOINT req');
      return result;
    } catch (err) {
      await testClient.query('ROLLBACK TO SAVEPOINT req');
      throw err;
    }
  }
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    await client.query("SELECT set_config('app.user_id', $1, true)", [userId]);
    const result = await fn(client);
    await client.query('COMMIT');
    return result;
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}

module.exports = { pool, query, withUser, useTestClient };
