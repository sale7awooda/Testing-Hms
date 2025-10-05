const { runQuery, getOne, getQuery } = require('../config/database');
const { generateToken } = require('../middleware/auth');

const authController = {
  login: async (req, res) => {
    try {
      const { username, password } = req.body;

      if (!username || !password) {
        return res.status(400).json({ error: 'Username and password are required' });
      }

      // Find user
      const user = await getOne(
        `SELECT u.*, d.name as department_name 
         FROM users u 
         LEFT JOIN departments d ON u.department_id = d.id 
         WHERE u.username = ? AND u.is_active = 1`,
        [username]
      );

      if (!user) {
        return res.status(401).json({ error: 'Invalid credentials' });
      }

      // Check password (simple comparison as requested)
      if (user.password !== password) {
        return res.status(401).json({ error: 'Invalid credentials' });
      }

      // Update last login
      await runQuery(
        'UPDATE users SET last_login = datetime("now") WHERE id = ?',
        [user.id]
      );

      // Generate token
      const token = generateToken(user.id);

      // Remove password from response
      const { password: _, ...userWithoutPassword } = user;

      res.json({
        message: 'Login successful',
        token,
        user: userWithoutPassword
      });
    } catch (error) {
      console.error('Login error:', error);
      res.status(500).json({ error: 'Server error during login' });
    }
  },

  createUser: async (req, res) => {
    try {
      // Only admins can create users
      if (req.user.role !== 'admin') {
        return res.status(403).json({ error: 'Only admins can create users' });
      }

      const { username, password, fullName, role, phone, email, departmentId } = req.body;

      // Check if username exists
      const existingUser = await getOne(
        'SELECT id FROM users WHERE username = ?',
        [username]
      );

      if (existingUser) {
        return res.status(400).json({ error: 'Username already exists' });
      }

      // Insert new user
      const result = await runQuery(
        `INSERT INTO users (username, password, full_name, role, phone, email, department_id) 
         VALUES (?, ?, ?, ?, ?, ?, ?)`,
        [username, password, fullName, role, phone, email, departmentId]
      );

      // Get created user
      const users = await getQuery(
        'SELECT id, username, full_name, role, phone, email, department_id, created_at FROM users WHERE id = ?',
        [result.id]
      );

      res.status(201).json({
        message: 'User created successfully',
        user: users[0]
      });
    } catch (error) {
      console.error('Create user error:', error);
      res.status(500).json({ error: 'Server error creating user' });
    }
  },

  getUsers: async (req, res) => {
    try {
      // Only admins can view all users
      if (req.user.role !== 'admin') {
        return res.status(403).json({ error: 'Only admins can view users' });
      }

      const users = await getQuery(
        `SELECT u.id, u.username, u.full_name, u.role, u.phone, u.email, 
                u.department_id, d.name as department_name, u.is_active, u.created_at, u.last_login
         FROM users u 
         LEFT JOIN departments d ON u.department_id = d.id 
         ORDER BY u.full_name`
      );

      res.json(users);
    } catch (error) {
      console.error('Get users error:', error);
      res.status(500).json({ error: 'Server error fetching users' });
    }
  },

  getCurrentUser: async (req, res) => {
    try {
      const users = await getQuery(
        `SELECT u.id, u.username, u.full_name, u.role, u.phone, u.email, 
                u.department_id, d.name as department_name, u.is_active, u.created_at, u.last_login
         FROM users u 
         LEFT JOIN departments d ON u.department_id = d.id 
         WHERE u.id = ?`,
        [req.user.id]
      );

      if (users.length === 0) {
        return res.status(404).json({ error: 'User not found' });
      }

      res.json(users[0]);
    } catch (error) {
      console.error('Get current user error:', error);
      res.status(500).json({ error: 'Server error fetching user' });
    }
  }
};

module.exports = authController;