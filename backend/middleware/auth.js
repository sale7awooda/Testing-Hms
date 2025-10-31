// middleware/auth.js - FIXED
const jwt = require('jsonwebtoken');
const { getOne } = require('../config/database');

const JWT_SECRET = process.env.JWT_SECRET || 'hospital-management-secret-key';

const authenticate = async (req, res, next) => {
  try {
    const token = req.header('Authorization')?.replace('Bearer ', '');

    if (!token) {
      console.log('❌ No token provided');
      return res.status(401).json({ error: 'No token, authorization denied' });
    }

    console.log('🔐 Token received, verifying...');
    const decoded = jwt.verify(token, JWT_SECRET);

    // Get user from database
    const user = await getOne(
      `SELECT u.id, u.username, u.full_name, u.role, u.is_active, d.name as department_name 
       FROM users u 
       LEFT JOIN departments d ON u.department_id = d.id 
       WHERE u.id = ? AND u.is_active = 1`,
      [decoded.userId]
    );

    if (!user) {
      console.log('❌ User not found or inactive for ID:', decoded.userId);
      return res.status(401).json({ error: 'Token is not valid' });
    }

    console.log('✅ User authenticated:', {
      id: user.id,
      username: user.username,
      role: user.role
    });

    req.user = user;
    next();
  } catch (error) {
    console.error('💥 Auth middleware error:', error.message);

    if (error.name === 'JsonWebTokenError') {
      return res.status(401).json({ error: 'Invalid token' });
    }
    if (error.name === 'TokenExpiredError') {
      return res.status(401).json({ error: 'Token expired' });
    }

    res.status(401).json({ error: 'Token is not valid' });
  }
};

const authorize = (roles = []) => {
  return (req, res, next) => {
    if (!req.user) {
      return res.status(401).json({ error: 'Authentication required' });
    }

    if (!roles.includes(req.user.role)) {
      console.log('❌ Authorization failed:', {
        userRole: req.user.role,
        requiredRoles: roles
      });
      return res.status(403).json({
        error: 'Access denied. Insufficient permissions.',
        requiredRoles: roles,
        userRole: req.user.role
      });
    }

    console.log('✅ User authorized:', {
      role: req.user.role,
      requiredRoles: roles
    });
    next();
  };
};

const generateToken = (userId) => {
  return jwt.sign({ userId }, JWT_SECRET, { expiresIn: '24h' });
};

module.exports = {
  authenticate,
  authorize,
  generateToken,
  JWT_SECRET,
  // authMiddleware: authenticate // Add this alias
};