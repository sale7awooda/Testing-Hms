const { pool } = require('../config/database');

const checkPermission = (module, action) => {
  return async (req, res, next) => {
    try {
      const userRole = req.user.role;
      
      // Get role permissions
      const [permissions] = await pool.execute(
        'SELECT permissions FROM role_permissions WHERE role = ?',
        [userRole]
      );

      if (permissions.length === 0) {
        return res.status(403).json({ error: 'Permission configuration not found' });
      }

      const rolePermissions = permissions[0].permissions;
      
      if (!rolePermissions[module] || !rolePermissions[module][action]) {
        return res.status(403).json({ 
          error: `Access denied: No ${action} permission for ${module}` 
        });
      }

      next();
    } catch (error) {
      res.status(500).json({ error: 'Permission check failed' });
    }
  };
};

module.exports = { checkPermission };