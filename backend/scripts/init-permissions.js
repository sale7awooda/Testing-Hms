const { runQuery, getQuery } = require('../config/database');

const rolePermissions = {
  admin: {
    dashboard: { view: true, create: true, edit: true, delete: true },
    patients: { view: true, create: true, edit: true, delete: true },
    appointments: { view: true, create: true, edit: true, delete: true },
    rooms: { view: true, create: true, edit: true, delete: true },
    operations: { view: true, create: true, edit: true, delete: true },
    laboratory: { view: true, create: true, edit: true, delete: true },
    billing: { view: true, create: true, edit: true, delete: true },
    hr: { view: true, create: true, edit: true, delete: true },
    reports: { view: true, create: true, edit: true, delete: true },
    settings: { view: true, create: true, edit: true, delete: true },
  },
  receptionist: {
    dashboard: { view: true, create: false, edit: false, delete: false },
    patients: { view: true, create: true, edit: true, delete: false },
    appointments: { view: true, create: true, edit: true, delete: true },
    rooms: { view: true, create: false, edit: false, delete: false },
    operations: { view: false, create: false, edit: false, delete: false },
    laboratory: { view: false, create: false, edit: false, delete: false },
    billing: { view: false, create: false, edit: false, delete: false },
    hr: { view: false, create: false, edit: false, delete: false },
    reports: { view: true, create: false, edit: false, delete: false },
    settings: { view: false, create: false, edit: false, delete: false },
  },
  manager: {
    dashboard: { view: true, create: false, edit: false, delete: false },
    patients: { view: true, create: true, edit: true, delete: false },
    appointments: { view: true, create: true, edit: true, delete: true },
    rooms: { view: true, create: true, edit: true, delete: true },
    operations: { view: true, create: true, edit: true, delete: true },
    laboratory: { view: true, create: true, edit: true, delete: true },
    billing: { view: true, create: true, edit: true, delete: true },
    hr: { view: true, create: true, edit: true, delete: true },
    reports: { view: true, create: true, edit: true, delete: true },
    settings: { view: true, create: true, edit: true, delete: true },
  },
  labtech: {
    dashboard: { view: true, create: false, edit: false, delete: false },
    patients: { view: true, create: false, edit: false, delete: false },
    appointments: { view: false, create: false, edit: false, delete: false },
    rooms: { view: false, create: false, edit: false, delete: false },
    operations: { view: false, create: false, edit: false, delete: false },
    laboratory: { view: true, create: true, edit: true, delete: false },
    billing: { view: false, create: false, edit: false, delete: false },
    hr: { view: false, create: false, edit: false, delete: false },
    reports: { view: true, create: true, edit: true, delete: false },
    settings: { view: false, create: false, edit: false, delete: false },
  },
  accountant: {
    dashboard: { view: true, create: false, edit: false, delete: false },
    patients: { view: true, create: false, edit: false, delete: false },
    appointments: { view: false, create: false, edit: false, delete: false },
    rooms: { view: false, create: false, edit: false, delete: false },
    operations: { view: false, create: false, edit: false, delete: false },
    laboratory: { view: false, create: false, edit: false, delete: false },
    billing: { view: true, create: true, edit: true, delete: true },
    hr: { view: true, create: false, edit: false, delete: false },
    reports: { view: true, create: true, edit: true, delete: false },
    settings: { view: false, create: false, edit: false, delete: false },
  }
};

async function initializePermissions() {
  try {
    console.log('🔄 Initializing role permissions...');
    
    // Check if role_permissions table exists
    const tables = await getQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='role_permissions'"
    );
    
    if (tables.length === 0) {
      console.log('❌ role_permissions table does not exist. Please run database initialization first.');
      return false;
    }

    for (const [role, permissions] of Object.entries(rolePermissions)) {
      const permissionsJson = JSON.stringify(permissions);
      
      // Check if role already exists
      const existing = await getQuery(
        'SELECT id FROM role_permissions WHERE role = ?',
        [role]
      );
      
      if (existing.length > 0) {
        // Update existing
        await runQuery(
          'UPDATE role_permissions SET permissions = ? WHERE role = ?',
          [permissionsJson, role]
        );
        console.log(`✅ Updated permissions for role: ${role}`);
      } else {
        // Insert new
        await runQuery(
          'INSERT INTO role_permissions (role, permissions) VALUES (?, ?)',
          [role, permissionsJson]
        );
        console.log(`✅ Created permissions for role: ${role}`);
      }
    }
    
    console.log('🎉 Role permissions initialized successfully');
    return true;
  } catch (error) {
    console.error('❌ Error initializing permissions:', error.message);
    return false;
  }
}

// Run if this file is executed directly
if (require.main === module) {
  initializePermissions()
    .then(success => {
      if (success) {
        console.log('✅ Permission initialization completed');
        process.exit(0);
      } else {
        console.log('❌ Permission initialization failed');
        process.exit(1);
      }
    })
    .catch(error => {
      console.error('💥 Unexpected error:', error);
      process.exit(1);
    });
}

module.exports = { initializePermissions };