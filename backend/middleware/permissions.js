const { getOne } = require('../config/database');

const checkPermission = (module, action) => {
  return async (req, res, next) => {
    try {
      // console.log('🔐 Permission check:', {
      //   user: req.user ? req.user.username : 'No user',
      //   role: req.user ? req.user.role : 'No role',
      //   module,
      //   action
      // });

      const userRole = req.user.role;
      
      // Get role permissions using getOne (for SQLite)
      const permissions = await getOne(
        'SELECT permissions FROM role_permissions WHERE role = ?',
        [userRole]
      );

      if (!permissions) {
        console.log('❌ No permission configuration found for role:', userRole);
        return res.status(403).json({ error: 'Permission configuration not found for your role' });
      }

      // Parse the JSON permissions
      const rolePermissions = JSON.parse(permissions.permissions);
      
      // console.log('📋 Role permissions:', JSON.stringify(rolePermissions, null, 2));
      console.log('🔍 Checking permission:', { module, action, hasAccess: rolePermissions[module]?.[action] });

      if (!rolePermissions[module]) {
        console.log('❌ Module not found:', module);
        return res.status(403).json({ 
          error: `Access denied: Module '${module}' not accessible for your role` 
        });
      }

      if (!rolePermissions[module][action]) {
        console.log('❌ Action not permitted:', { module, action });
        return res.status(403).json({ 
          error: `Access denied: No ${action} permission for ${module}` 
        });
      }

      console.log('✅ Permission granted');
      next();
    } catch (error) {
      console.error('💥 Permission check error:', error);
      res.status(500).json({ error: 'Permission check failed: ' + error.message });
    }
  };
};

module.exports = { checkPermission };