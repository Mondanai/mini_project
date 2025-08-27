const express = require('express');
const bcrypt = require('bcrypt');
const mysql = require('mysql2/promise');
const cors = require('cors');

const app = express();
app.use(express.json());
app.use(cors());

const DB_HOST = 'localhost';
const DB_USER = 'root';
const DB_PASSWORD = '';
const DB_NAME = 'mobile';

let pool;
(async () => {
  pool = await mysql.createPool({
    host: DB_HOST,
    user: DB_USER,
    password: DB_PASSWORD,
    database: DB_NAME,
    waitForConnections: true,
    connectionLimit: 10,
    queueLimit: 0,
    dateStrings: true,
  });
})();

const PORT = 3000;
app.listen(PORT, () => {
  console.log('Server is running at port ' + PORT);
});

app.get('/health', (req, res) => res.status(200).json({ ok: true }));

app.get('/password/:pass', async (req, res) => {
  try {
    const hash = await bcrypt.hash(req.params.pass, 10);
    res.status(200).send(hash);
  } catch (e) {
    res.status(500).send('Hashing error');
  }
});

app.post('/register', async (req, res) => {
  try {
    const { username, password } = req.body || {};
    if (!username || !password) {
      return res.status(400).json({ error: 'username & password required' });
    }
    const hash = await bcrypt.hash(password, 10);
    const [result] = await pool.execute(
      'INSERT INTO user (username, password) VALUES (?, ?)',
      [username, hash]
    );
    res.status(201).json({ message: 'User created', user_id: result.insertId, username });
  } catch (e) {
    if (e && e.code === 'ER_DUP_ENTRY') {
      return res.status(409).json({ error: 'Username already exists' });
    }
    console.error(e);
    res.status(500).json({ error: 'Server error' });
  }
});
//-----------login1-------------
app.post('/login', async (req, res) => {
  try {
    const { username, password } = req.body || {};
    if (!username || !password) {
      return res.status(400).json({ error: 'username & password required' });
    }

    const [rows] = await pool.execute(
      'SELECT id, username, password FROM user WHERE username = ?',
      [username]
    );

    if (!rows || rows.length === 0) {
      return res.status(401).json({ error: 'Invalid username or password' });
    }

    const user = rows[0];
    const ok = await bcrypt.compare(password, user.password);
    if (!ok) {
      return res.status(401).json({ error: 'Invalid username or password' });
    }

    res.status(200).json({ message: 'Login successful', user_id: user.id, username: user.username });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: 'Authentication error' });
  }
});
//-------------All Oreder--------------
app.get('/expenses/all/:userId', async (req, res) => {
  try {
    const { userId } = req.params;
    const [rows] = await pool.execute(
      'SELECT * FROM expense WHERE user_id = ? ORDER BY id ASC',
      [userId]
    );
    res.status(200).json(rows);
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: 'Database error' });
  }
});
//------------Order today--------
app.get('/expenses/today/:userId', async (req, res) => {
  try {
    const { userId } = req.params;
    const [rows] = await pool.execute(
      'SELECT * FROM expense WHERE user_id = ? AND DATE(date) = CURDATE() ORDER BY id ASC',
      [userId]
    );
    res.status(200).json(rows);
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: 'Database error' });
  }
});
//-------------search---------------
app.get('/expenses/search/:userId', async (req, res) => {
  try {
    const { userId } = req.params;
    const item = (req.query.item || '').toString();
    const [rows] = await pool.execute(
      'SELECT * FROM expense WHERE user_id = ? AND item LIKE ? ORDER BY id ASC',
      [userId, `%${item}%`]
    );
    res.status(200).json(rows);
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: 'Database error' });
  }
});
//-------------add item-----------
app.post('/expenses/add', async (req, res) => {
  try {
    const { userId, item, paid } = req.body || {};
    if (!userId || !item || paid == null) {
      return res.status(400).json({ error: 'userId, item, paid required' });
    }
    const [result] = await pool.execute(
      'INSERT INTO expense (user_id, item, paid, date) VALUES (?, ?, ?, NOW())',
      [userId, item, Number(paid)]
    );
    res.status(201).json({ message: 'Expense added successfully', id: result.insertId });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: 'Database error' });
  }
});
//----------------delete item-----------
app.delete('/expenses/delete/:expenseId/:userId', async (req, res) => {
  try {
    const { expenseId, userId } = req.params;
    const [result] = await pool.execute(
      'DELETE FROM expense WHERE id = ? AND user_id = ?',
      [expenseId, userId]
    );
    if (result.affectedRows === 0) {
      return res.status(404).json({ message: 'Expense not found or not permitted' });
    }
    res.status(200).json({ message: 'Expense deleted successfully' });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: 'Database error' });
  }
});