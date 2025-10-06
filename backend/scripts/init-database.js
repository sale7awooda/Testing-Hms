const { runQuery, getQuery, initDatabase } = require('../config/database');

const initializeDefaultData = async () => {
  try {
    console.log('Starting default data initialization...');

    // First, initialize the database tables
    await initDatabase();
    console.log('✅ Database tables created successfully');

    // Insert default departments
    const departments = [
      ['Cardiology', 'Heart and cardiovascular diseases'],
      ['Pediatrics', 'Medical care for infants, children, and adolescents'],
      ['Surgery', 'Surgical procedures and operations'],
      ['Orthopedics', 'Bones, joints, and musculoskeletal system'],
      ['Neurology', 'Nervous system disorders'],
      ['Radiology', 'Medical imaging and diagnosis'],
      ['Laboratory', 'Medical tests and analysis'],
      ['Emergency', 'Emergency medical care'],
      ['Pharmacy', 'Medication dispensing and management'],
      ['Administration', 'Hospital administration and management']
    ];

    console.log('📝 Inserting departments...');
    for (const [name, description] of departments) {
      await runQuery(
        'INSERT OR IGNORE INTO departments (name, description) VALUES (?, ?)',
        [name, description]
      );
    }
    console.log('✅ Departments inserted');

    // Insert default admin user
    console.log('👤 Creating Default users...');
    await runQuery(
      `INSERT OR IGNORE INTO users (username, password, full_name, role, is_active) 
       VALUES ('admin', 'admin123', 'Administrator', 'admin', 1)`
    ); await runQuery(
      `INSERT OR IGNORE INTO users (username, password, full_name, role, is_active) 
       VALUES ('reception', 'Reception123', 'Reception', 'receptionist', 1)`
    ); await runQuery(
      `INSERT OR IGNORE INTO users (username, password, full_name, role, is_active) 
       VALUES ('manager', 'Manager123', 'System Manager', 'manager', 1)`
    ); await runQuery(
      `INSERT OR IGNORE INTO users (username, password, full_name, role, is_active) 
       VALUES ('labtech', 'Labtech123', 'labTech', 'labTech', 1)`
    ); await runQuery(
      `INSERT OR IGNORE INTO users (username, password, full_name, role, is_active) 
       VALUES ('accountant', 'Accountant123', 'accountant', 'accountant', 1)`
    );
    console.log('✅ Defailt users created');

    // Insert role permissions
    console.log('🔐 Setting up role permissions...');
    const permissions = {
      admin: {
        dashboard: { view: true, create: true, edit: true, delete: true },
        patients: { view: true, create: true, edit: true, delete: true },
        appointments: { view: true, create: true, edit: true, delete: true },
        clinics: { view: true, create: true, edit: true, delete: true },
        rooms: { view: true, create: true, edit: true, delete: true },
        laboratory: { view: true, create: true, edit: true, delete: true },
        billing: { view: true, create: true, edit: true, delete: true },
        hr: { view: true, create: true, edit: true, delete: true },
        reports: { view: true, create: true, edit: true, delete: true },
        settings: { view: true, create: true, edit: true, delete: true }
      },
      receptionist: {
        dashboard: { view: true, create: false, edit: false, delete: false },
        patients: { view: true, create: true, edit: true, delete: false },
        appointments: { view: true, create: true, edit: true, delete: true },
        clinics: { view: true, create: true, edit: true, delete: false },
        rooms: { view: true, create: false, edit: false, delete: false },
        laboratory: { view: false, create: false, edit: false, delete: false },
        billing: { view: false, create: false, edit: false, delete: false },
        hr: { view: false, create: false, edit: false, delete: false },
        reports: { view: true, create: false, edit: false, delete: false },
        settings: { view: false, create: false, edit: false, delete: false }
      },
      manager: {
        dashboard: { view: true, create: false, edit: false, delete: false },
        patients: { view: true, create: true, edit: true, delete: false },
        appointments: { view: true, create: true, edit: true, delete: true },
        clinics: { view: true, create: true, edit: true, delete: true },
        rooms: { view: true, create: true, edit: true, delete: true },
        laboratory: { view: true, create: true, edit: true, delete: true },
        billing: { view: true, create: true, edit: true, delete: true },
        hr: { view: true, create: true, edit: true, delete: true },
        reports: { view: true, create: true, edit: true, delete: true },
        settings: { view: true, create: true, edit: true, delete: true }
      },
      labTech: {
        dashboard: { view: true, create: false, edit: false, delete: false },
        patients: { view: true, create: false, edit: false, delete: false },
        appointments: { view: false, create: false, edit: false, delete: false },
        clinics: { view: false, create: false, edit: false, delete: false },
        rooms: { view: false, create: false, edit: false, delete: false },
        laboratory: { view: true, create: true, edit: true, delete: false },
        billing: { view: false, create: false, edit: false, delete: false },
        hr: { view: false, create: false, edit: false, delete: false },
        reports: { view: true, create: false, edit: false, delete: false },
        settings: { view: false, create: false, edit: false, delete: false }
      },
      accountant: {
        dashboard: { view: true, create: false, edit: false, delete: false },
        patients: { view: true, create: false, edit: false, delete: false },
        appointments: { view: false, create: false, edit: false, delete: false },
        clinics: { view: false, create: false, edit: false, delete: false },
        rooms: { view: false, create: false, edit: false, delete: false },
        laboratory: { view: false, create: false, edit: false, delete: false },
        billing: { view: true, create: true, edit: true, delete: true },
        hr: { view: true, create: false, edit: false, delete: false },
        reports: { view: true, create: true, edit: true, delete: false },
        settings: { view: false, create: false, edit: false, delete: false }
      }
    };

    for (const [role, permissionData] of Object.entries(permissions)) {
      await runQuery(
        'INSERT OR IGNORE INTO role_permissions (role, permissions) VALUES (?, ?)',
        [role, JSON.stringify(permissionData)]
      );
    }
    console.log('✅ Role permissions set up');

    // Insert default system settings
    console.log('⚙️ Configuring system settings...');
    const systemSettings = {
      hospitalName: 'All Care Hospital',
      hospitalAddress: 'Main Market,Atbara City,River Nile State',
      hospitalPhone: '+1234567890',
      hospitalEmail: 'info@allcare.com',
      workingHours: {
        morning: { start: '08:00', end: '16:00' },
        evening: { start: '16:00', end: '00:00' },
        night: { start: '00:00', end: '08:00' }
      },
      billingSettings: {
        taxRate: 0.0,
        currency: 'SDG',
        paymentMethods: ['cash', 'online_banking']
      },
      labSettings: {
        resultTime: 24,
        urgentTime: 4,
        normalRanges: {}
      }
    };

    await runQuery(
      `INSERT OR IGNORE INTO system_settings 
       (hospital_name, hospital_address, hospital_phone, hospital_email, working_hours, billing_settings, lab_settings) 
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [
        systemSettings.hospitalName,
        systemSettings.hospitalAddress,
        systemSettings.hospitalPhone,
        systemSettings.hospitalEmail,
        JSON.stringify(systemSettings.workingHours),
        JSON.stringify(systemSettings.billingSettings),
        JSON.stringify(systemSettings.labSettings)
      ]
    );
    console.log('✅ System settings configured');

    console.log('🎉 Default data initialization completed successfully');

    // Show what was created
    const deptCount = await getQuery('SELECT COUNT(*) as count FROM departments');
    const userCount = await getQuery('SELECT COUNT(*) as count FROM users');
    const permCount = await getQuery('SELECT COUNT(*) as count FROM role_permissions');

    console.log('\n📊 Summary:');
    console.log(`   Departments: ${deptCount[0].count}`);
    console.log(`   Users: ${userCount[0].count}`);
    console.log(`   Role Permissions: ${permCount[0].count}`);

  } catch (error) {
    console.error('❌ Default data initialization failed:', error.message);
    process.exit(1);
  }
};

// Run initialization
initializeDefaultData();