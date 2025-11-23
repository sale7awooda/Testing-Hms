// config/database.js - COMPLETELY REFACTORED VERSION
const sqlite3 = require('sqlite3').verbose();
const path = require('path');
const bcrypt = require('bcrypt');

const dbPath = path.join(__dirname, '..', 'hospital_management.db');

// Create the database instance
const db = new sqlite3.Database(dbPath, (err) => {
  if (err) {
    console.error('Error opening database:', err.message);
  } else {
    console.log('Connected to SQLite database.');

    // Enable foreign keys and better concurrency handling
    db.run('PRAGMA foreign_keys = ON');
    db.run('PRAGMA journal_mode = WAL');
    db.run('PRAGMA busy_timeout = 5000');
  }
});

// Enhanced helper functions with better error handling and logging
const runQuery = (sql, params = []) => {
  return new Promise((resolve, reject) => {
    const startTime = Date.now();
    console.log('📝 Executing query:', sql);
    console.log('📝 With params:', params);

    db.run(sql, params, function (err) {
      const duration = Date.now() - startTime;
      if (err) {
        console.error(`❌ Database run error (${duration}ms):`, err);
        console.error('❌ SQL:', sql);
        console.error('❌ Params:', params);
        reject(err);
      } else {
        console.log(`✅ Database run successful (${duration}ms) - lastID: ${this.lastID}, changes: ${this.changes}`);
        resolve({
          id: this.lastID,
          lastID: this.lastID,
          changes: this.changes
        });
      }
    });
  });
};

const getQuery = (sql, params = []) => {
  return new Promise((resolve, reject) => {
    const startTime = Date.now();
    db.all(sql, params, (err, rows) => {
      const duration = Date.now() - startTime;
      if (err) {
        console.error(`❌ Database getQuery error (${duration}ms):`, err);
        reject(err);
      } else {
        console.log(`✅ Database getQuery successful (${duration}ms) - rows: ${rows.length}`);
        resolve(rows);
      }
    });
  });
};

const getOne = (sql, params = []) => {
  return new Promise((resolve, reject) => {
    const startTime = Date.now();
    db.get(sql, params, (err, row) => {
      const duration = Date.now() - startTime;
      if (err) {
        console.error(`❌ Database getOne error (${duration}ms):`, err);
        reject(err);
      } else {
        console.log(`✅ Database getOne successful (${duration}ms) - found: ${!!row}`);
        resolve(row);
      }
    });
  });
};

// Enhanced transaction support with timeout
const withTransaction = async (operations) => {
  let transactionStarted = false;
  try {
    await runQuery('BEGIN TRANSACTION');
    transactionStarted = true;
    
    const result = await operations();
    
    await runQuery('COMMIT');
    transactionStarted = false;
    
    return result;
  } catch (error) {
    if (transactionStarted) {
      await runQuery('ROLLBACK');
    }
    throw error;
  }
};

const beginTransaction = () => runQuery('BEGIN TRANSACTION');
const commitTransaction = () => runQuery('COMMIT');
const rollbackTransaction = () => runQuery('ROLLBACK');

// Database instance getter
const getDb = () => {
  return Promise.resolve(db);
};

// Initialize database tables - REFACTORED WITH BILL_ID
const initDatabase = async () => {
  try {
    console.log('Creating database tables...');

    // Users table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT UNIQUE NOT NULL,
        password TEXT NOT NULL,
        full_name TEXT NOT NULL,
        role TEXT CHECK(role IN ('admin', 'receptionist', 'manager', 'labTech', 'accountant')) NOT NULL,
        phone TEXT,
        email TEXT,
        department_id INTEGER,
        is_active BOOLEAN DEFAULT 1,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        last_login DATETIME,
        FOREIGN KEY (department_id) REFERENCES departments(id)
      )
    `);
    console.log('✅ Users table created');

    // Departments table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS departments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        description TEXT,
        is_active BOOLEAN DEFAULT 1,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP
      )
    `);
    console.log('✅ Departments table created');

    // Role permissions table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS role_permissions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        role TEXT CHECK(role IN ('admin', 'receptionist', 'manager', 'labTech', 'accountant')) NOT NULL UNIQUE,
        permissions TEXT NOT NULL,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP
      )
    `);
    console.log('✅ Role permissions table created');

    // Patients table with emergency contact and insurance
    await runQuery(`
      CREATE TABLE IF NOT EXISTS patients (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_id TEXT UNIQUE NOT NULL,
        full_name TEXT NOT NULL,
        phone TEXT NOT NULL,
        address TEXT NOT NULL,
        age INTEGER NOT NULL CHECK(age >= 0 AND age <= 150),
        gender TEXT CHECK(gender IN ('male', 'female', 'other')) NOT NULL,
        type TEXT CHECK(type IN ('inpatient', 'outpatient', 'emergency')) NOT NULL DEFAULT 'outpatient',
        symptoms TEXT,
        medical_history TEXT,
        has_insurance BOOLEAN DEFAULT 0,
        insurance_details TEXT,
        emergency_contacts TEXT,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
      )
    `);
    await runQuery(`CREATE INDEX IF NOT EXISTS idx_patient_id ON patients(patient_id)`);
    await runQuery(`CREATE INDEX IF NOT EXISTS idx_patient_phone ON patients(phone)`);
    console.log('✅ Patients table created');

    // Medical Staff table - SEPARATE FROM USERS
    await runQuery(`
      CREATE TABLE IF NOT EXISTS medical_staff (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        full_name TEXT NOT NULL,
        staff_type TEXT CHECK(staff_type IN ('doctor', 'nurse', 'anesthesiologist', 'technician', 'medical_assistant')) NOT NULL,
        license_number TEXT,
        employee_id TEXT UNIQUE NOT NULL,
        specialization TEXT,
        department TEXT,
        qualifications TEXT,
        years_of_experience INTEGER DEFAULT 0 CHECK(years_of_experience >= 0),
        consultation_fee REAL DEFAULT 0 CHECK(consultation_fee >= 0),
        is_available BOOLEAN DEFAULT 1,
        available_days TEXT DEFAULT '["monday","tuesday","wednesday","thursday","friday"]',
        available_time_start TIME DEFAULT '09:00',
        available_time_end TIME DEFAULT '17:00',
        max_daily_appointments INTEGER DEFAULT 10 CHECK(max_daily_appointments >= 0),
        shift TEXT CHECK(shift IN ('morning', 'evening', 'night')) DEFAULT 'morning',
        phone TEXT,
        email TEXT,
        address TEXT,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
      )
    `);
    await runQuery(`CREATE INDEX IF NOT EXISTS idx_medical_staff_employee_id ON medical_staff(employee_id)`);
    await runQuery(`CREATE INDEX IF NOT EXISTS idx_medical_staff_available ON medical_staff(is_available)`);
    console.log('✅ Medical Staff table created');

    // Nurse Services table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS nurse_services (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        service_name TEXT NOT NULL,
        service_code TEXT UNIQUE NOT NULL,
        description TEXT,
        base_fee REAL NOT NULL DEFAULT 0 CHECK(base_fee >= 0),
        duration_minutes INTEGER DEFAULT 30 CHECK(duration_minutes > 0),
        is_active BOOLEAN DEFAULT 1,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
      )
    `);
    console.log('✅ Nurse Services table created');

    // REFACTORED: Appointments table with BILL_ID
    await runQuery(`
      CREATE TABLE IF NOT EXISTS appointments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_id INTEGER NOT NULL,
        medical_staff_id INTEGER NOT NULL,
        appointment_date DATE NOT NULL,
        appointment_time TIME NOT NULL,
        type TEXT NOT NULL DEFAULT 'consultation',
        service_type TEXT,
        reason TEXT,
        is_emergency BOOLEAN DEFAULT FALSE,
        status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending', 'scheduled', 'completed', 'cancelled', 'no_show')),
        billing_status TEXT NOT NULL DEFAULT 'unbilled' CHECK(billing_status IN ('unbilled', 'billed', 'paid', 'refunded')),
        service_fee DECIMAL(10,2) DEFAULT 0 CHECK(service_fee >= 0),
        bill_id INTEGER, 
        has_bill BOOLEAN DEFAULT 0, 
        notes TEXT,
        created_by_id INTEGER NOT NULL,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE CASCADE,
        FOREIGN KEY (medical_staff_id) REFERENCES medical_staff(id) ON DELETE CASCADE,
        FOREIGN KEY (created_by_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY (bill_id) REFERENCES billing(id) ON DELETE SET NULL
      )
    `);
    await runQuery(`CREATE INDEX IF NOT EXISTS idx_appointment_date ON appointments(appointment_date)`);
    await runQuery(`CREATE INDEX IF NOT EXISTS idx_appointment_status ON appointments(status)`);
    await runQuery(`CREATE INDEX IF NOT EXISTS idx_appointment_billing_status ON appointments(billing_status)`);
    await runQuery(`CREATE INDEX IF NOT EXISTS idx_appointment_bill_id ON appointments(bill_id)`); 
    await runQuery(`CREATE INDEX IF NOT EXISTS idx_appointment_has_bill ON appointments(has_bill)`); 
    console.log('✅ REFACTORED Appointments table created with bill_id');

    // Patient History table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS patient_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_id INTEGER NOT NULL,
        service_type TEXT CHECK(service_type IN ('appointment', 'admission', 'operation', 'nurse_consultation', 'lab_test', 'emergency')) NOT NULL,
        service_id INTEGER NOT NULL,
        service_date DATETIME NOT NULL,
        description TEXT NOT NULL,
        provider_name TEXT,
        provider_type TEXT,
        status TEXT,
        notes TEXT,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE CASCADE
      )
    `);
    await runQuery(`CREATE INDEX IF NOT EXISTS idx_patient_history_patient_id ON patient_history(patient_id)`);
    await runQuery(`CREATE INDEX IF NOT EXISTS idx_patient_history_service_date ON patient_history(service_date)`);
    console.log('✅ Patient History table created');

    // Enhanced Billing table - UPDATED TO SUPPORT BILL_ID REFERENCE
    await runQuery(`
      CREATE TABLE IF NOT EXISTS billing (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_id INTEGER NOT NULL,
        appointment_id INTEGER,
        bill_number TEXT UNIQUE NOT NULL,
        bill_date DATETIME DEFAULT CURRENT_TIMESTAMP,
        due_date DATETIME,
        total_amount REAL NOT NULL CHECK(total_amount >= 0),
        discount_amount REAL DEFAULT 0 CHECK(discount_amount >= 0),
        final_amount REAL NOT NULL CHECK(final_amount >= 0),
        paid_amount REAL DEFAULT 0 CHECK(paid_amount >= 0),
        balance_amount REAL GENERATED ALWAYS AS (final_amount - paid_amount) VIRTUAL,
        payment_status TEXT CHECK(payment_status IN ('pending', 'partial', 'paid', 'overdue', 'refunded', 'cancelled')) DEFAULT 'pending',
        payment_date DATETIME,
        payment_method TEXT CHECK(payment_method IN ('cash', 'mobile_banking', 'insurance', 'bank_transfer', 'other')) DEFAULT 'cash',
        payment_reference TEXT,
        bank_name TEXT,
        transaction_id TEXT,
        transaction_date DATETIME,
        insurance_claim_number TEXT,
        insurance_claim_status TEXT CHECK(insurance_claim_status IN ('pending', 'submitted', 'approved', 'rejected', 'paid', 'claimed')) DEFAULT 'pending',
        insurance_paid_amount REAL DEFAULT 0 CHECK(insurance_paid_amount >= 0),
        insurance_notes TEXT,
        refund_amount REAL DEFAULT 0 CHECK(refund_amount >= 0),
        refund_reason TEXT,
        refund_date DATETIME,
        refunded_by_id INTEGER,
        created_by_id INTEGER NOT NULL,
        notes TEXT,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE CASCADE,
        FOREIGN KEY (appointment_id) REFERENCES appointments(id) ON DELETE SET NULL,
        FOREIGN KEY (created_by_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY (refunded_by_id) REFERENCES users(id) ON DELETE SET NULL,
        CHECK (paid_amount <= final_amount),
        CHECK (discount_amount <= total_amount),
        CHECK (refund_amount <= paid_amount)
      )
    `);
    await runQuery(`CREATE INDEX IF NOT EXISTS idx_billing_appointment_id ON billing(appointment_id)`);
    await runQuery(`CREATE INDEX IF NOT EXISTS idx_billing_payment_status ON billing(payment_status)`);
    await runQuery(`CREATE INDEX IF NOT EXISTS idx_billing_bill_number ON billing(bill_number)`);
    console.log('✅ Billing table created');

    // Billing items table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS billing_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        billing_id INTEGER NOT NULL,
        service_type TEXT NOT NULL,
        service_id INTEGER,
        service_name TEXT NOT NULL,
        description TEXT,
        quantity REAL NOT NULL DEFAULT 1 CHECK(quantity > 0),
        unit_price REAL NOT NULL CHECK(unit_price >= 0),
        total_price REAL NOT NULL CHECK(total_price >= 0),
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (billing_id) REFERENCES billing(id) ON DELETE CASCADE
      )
    `);
    await runQuery(`CREATE INDEX IF NOT EXISTS idx_billing_items_billing_id ON billing_items(billing_id)`);
    console.log('✅ Billing items table created');

    // Enhanced Treasury table (FIXED)
    await runQuery(`
      CREATE TABLE IF NOT EXISTS treasury (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transaction_type TEXT CHECK(transaction_type IN ('income', 'expense', 'refund', 'adjustment')) NOT NULL,
        category TEXT NOT NULL,
        amount REAL NOT NULL CHECK(amount != 0),
        payment_method TEXT CHECK(payment_method IN ('cash', 'mobile_banking', 'insurance', 'bank_transfer', 'other')) NOT NULL,
        reference_number TEXT UNIQUE,
        description TEXT NOT NULL,
        billing_id INTEGER,
        patient_id INTEGER,
        appointment_id INTEGER,
        bank_name TEXT,
        transaction_date DATETIME DEFAULT CURRENT_TIMESTAMP,
        status TEXT CHECK(status IN ('pending', 'completed', 'cancelled', 'reconciled')) DEFAULT 'completed',
        reconciled_at DATETIME,
        reconciled_by_id INTEGER,
        created_by_id INTEGER NOT NULL,
        notes TEXT,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (billing_id) REFERENCES billing(id) ON DELETE SET NULL,
        FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE SET NULL,
        FOREIGN KEY (appointment_id) REFERENCES appointments(id) ON DELETE SET NULL,
        FOREIGN KEY (created_by_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY (reconciled_by_id) REFERENCES users(id) ON DELETE SET NULL
      )
    `);
    await runQuery(`CREATE INDEX IF NOT EXISTS idx_treasury_transaction_date ON treasury(transaction_date)`);
    await runQuery(`CREATE INDEX IF NOT EXISTS idx_treasury_transaction_type ON treasury(transaction_type)`);

    // Treasury categories table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS treasury_categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        type TEXT CHECK(type IN ('income', 'expense')) NOT NULL,
        description TEXT,
        is_active BOOLEAN DEFAULT 1,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP
      )
    `);

    // Treasury reconciliation table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS treasury_reconciliation (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        reconciliation_date DATE NOT NULL UNIQUE,
        opening_balance REAL NOT NULL,
        closing_balance REAL NOT NULL,
        total_income REAL NOT NULL CHECK(total_income >= 0),
        total_expenses REAL NOT NULL CHECK(total_expenses >= 0),
        expected_cash REAL NOT NULL,
        actual_cash REAL NOT NULL,
        discrepancy REAL NOT NULL,
        status TEXT CHECK(status IN ('pending', 'completed', 'adjusted')) DEFAULT 'pending',
        notes TEXT,
        reconciled_by_id INTEGER NOT NULL,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (reconciled_by_id) REFERENCES users(id) ON DELETE CASCADE
      )
    `);

    // Cash drawer table for daily operations
    await runQuery(`
      CREATE TABLE IF NOT EXISTS cash_drawer (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date DATE NOT NULL UNIQUE,
        opening_balance REAL NOT NULL DEFAULT 0 CHECK(opening_balance >= 0),
        closing_balance REAL DEFAULT 0 CHECK(closing_balance >= 0),
        total_cash_sales REAL DEFAULT 0 CHECK(total_cash_sales >= 0),
        total_cash_refunds REAL DEFAULT 0 CHECK(total_cash_refunds >= 0),
        expected_cash REAL GENERATED ALWAYS AS (opening_balance + total_cash_sales - total_cash_refunds) VIRTUAL,
        actual_cash REAL DEFAULT 0 CHECK(actual_cash >= 0),
        discrepancy REAL GENERATED ALWAYS AS (actual_cash - expected_cash) VIRTUAL,
        status TEXT CHECK(status IN ('open', 'closed', 'reconciled')) DEFAULT 'open',
        opened_by_id INTEGER NOT NULL,
        closed_by_id INTEGER,
        opened_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        closed_at DATETIME,
        notes TEXT,
        FOREIGN KEY (opened_by_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY (closed_by_id) REFERENCES users(id) ON DELETE SET NULL
      )
    `);
    await runQuery(`CREATE INDEX IF NOT EXISTS idx_cash_drawer_date ON cash_drawer(date)`);

    console.log('✅ Treasury tables created');

    // Payment transactions table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS payment_transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        billing_id INTEGER NOT NULL,
        amount REAL NOT NULL CHECK(amount > 0),
        payment_method TEXT CHECK(payment_method IN ('cash', 'mobile_banking', 'insurance', 'bank_transfer', 'other')) NOT NULL,
        bank_name TEXT,
        transaction_id TEXT,
        reference_number TEXT,
        transaction_date DATETIME DEFAULT CURRENT_TIMESTAMP,
        notes TEXT,
        created_by_id INTEGER NOT NULL,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (billing_id) REFERENCES billing(id) ON DELETE CASCADE,
        FOREIGN KEY (created_by_id) REFERENCES users(id) ON DELETE CASCADE
      )
    `);

    // Refund transactions table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS refund_transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        billing_id INTEGER NOT NULL,
        amount REAL NOT NULL CHECK(amount > 0),
        refund_method TEXT CHECK(refund_method IN ('cash', 'mobile_banking', 'bank_transfer', 'other')) NOT NULL,
        reference_number TEXT,
        reason TEXT NOT NULL,
        notes TEXT,
        processed_by_id INTEGER NOT NULL,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (billing_id) REFERENCES billing(id) ON DELETE CASCADE,
        FOREIGN KEY (processed_by_id) REFERENCES users(id) ON DELETE CASCADE
      )
    `);

    // Insurance claims tracking table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS insurance_claims (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        billing_id INTEGER NOT NULL,
        claim_number TEXT UNIQUE NOT NULL,
        insurance_company TEXT NOT NULL,
        policy_number TEXT,
        claimed_amount REAL NOT NULL CHECK(claimed_amount > 0),
        approved_amount REAL DEFAULT 0 CHECK(approved_amount >= 0),
        status TEXT CHECK(status IN ('pending', 'submitted', 'approved', 'rejected', 'paid', 'claimed')) DEFAULT 'pending',
        submission_date DATETIME,
        approval_date DATETIME,
        payment_date DATETIME,
        notes TEXT,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (billing_id) REFERENCES billing(id) ON DELETE CASCADE
      )
    `);

    // Nurse services log table for tracking nurse service appointments
    await runQuery(`
      CREATE TABLE IF NOT EXISTS nurse_services_log (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_id INTEGER NOT NULL,
        service_id INTEGER NOT NULL,
        nurse_id INTEGER,
        service_date DATETIME NOT NULL,
        duration_minutes INTEGER DEFAULT 30 CHECK(duration_minutes > 0),
        notes TEXT,
        status TEXT CHECK(status IN ('scheduled', 'in_progress', 'completed', 'cancelled')) DEFAULT 'scheduled',
        created_by_id INTEGER NOT NULL,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE CASCADE,
        FOREIGN KEY (service_id) REFERENCES nurse_services(id) ON DELETE CASCADE,
        FOREIGN KEY (nurse_id) REFERENCES medical_staff(id) ON DELETE SET NULL,
        FOREIGN KEY (created_by_id) REFERENCES users(id) ON DELETE CASCADE
      )
    `);
    console.log('✅ Nurse services log table created');

    // System settings table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS system_settings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        hospital_name TEXT NOT NULL DEFAULT 'All Care Hospital',
        hospital_address TEXT NOT NULL DEFAULT 'Main Market, Atbara City, River Nile State',
        hospital_phone TEXT NOT NULL DEFAULT '+1234567890',
        hospital_email TEXT NOT NULL DEFAULT 'info@allcare.com',
        working_hours TEXT NOT NULL DEFAULT '{"morning":{"start":"08:00","end":"16:00"},"evening":{"start":"16:00","end":"00:00"},"night":{"start":"00:00","end":"08:00"}}',
        billing_settings TEXT NOT NULL DEFAULT '{"taxRate":0.0,"currency":"SDG","paymentMethods":["cash","mobile_banking","insurance","bank_transfer"],"autoGenerateBills":false,"dueDays":7}',
        lab_settings TEXT NOT NULL DEFAULT '{"resultTime":24,"urgentTime":4,"normalRanges":{}}',
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
      )
    `);
    console.log('✅ System settings table created');

    console.log('🎉 All database tables initialized successfully');

    // Insert default data
    await insertDefaultData();
  } catch (error) {
    console.error('❌ Database initialization error:', error);
    throw error;
  }
};

// Hash password function
const hashPassword = async (password) => {
  const saltRounds = 10;
  return await bcrypt.hash(password, saltRounds);
};

// Insert default nurse services
const insertDefaultNurseServices = async () => {
  try {
    console.log('📝 Inserting default nurse services...');

    const defaultServices = [
      {
        service_name: 'Minor Service',
        service_code: 'NUR_MINOR',
        description: 'Basic nursing service (vital signs, basic care)',
        base_fee: 5.00,
        duration_minutes: 15
      },
      {
        service_name: 'Medium Service',
        service_code: 'NUR_MEDIUM',
        description: 'Intermediate nursing service (dressing changes, injections)',
        base_fee: 10.00,
        duration_minutes: 30
      },
      {
        service_name: 'Major Service',
        service_code: 'NUR_MAJOR',
        description: 'Comprehensive nursing service (complex procedures, monitoring)',
        base_fee: 15.00,
        duration_minutes: 60
      },
      {
        service_name: 'Emergency Triage',
        service_code: 'NUR_TRIAGE',
        description: 'Emergency patient assessment and triage',
        base_fee: 8.00,
        duration_minutes: 20
      },
      {
        service_name: 'Medication Administration',
        service_code: 'NUR_MEDICATION',
        description: 'Medication preparation and administration',
        base_fee: 7.00,
        duration_minutes: 15
      }
    ];

    for (const service of defaultServices) {
      const existingService = await getOne('SELECT id FROM nurse_services WHERE service_code = ?', [service.service_code]);
      if (!existingService) {
        await runQuery(
          'INSERT INTO nurse_services (service_name, service_code, description, base_fee, duration_minutes) VALUES (?, ?, ?, ?, ?)',
          [service.service_name, service.service_code, service.description, service.base_fee, service.duration_minutes]
        );
        console.log(`✅ Created nurse service: ${service.service_name}`);
      }
    }
  } catch (error) {
    console.error('❌ Error inserting default nurse services:', error);
    throw error;
  }
};

// Insert comprehensive default data
const insertDefaultData = async () => {
  try {
    console.log('📝 Checking and inserting default data...');

    // Insert default departments
    console.log('📝 Checking departments...');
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
      ['Administration', 'Hospital administration and management'],
      ['ICU', 'Intensive Care Unit'],
      ['Maternity', 'Pregnancy and childbirth care']
    ];

    for (const [name, description] of departments) {
      const existingDept = await getOne('SELECT id FROM departments WHERE name = ?', [name]);
      if (!existingDept) {
        await runQuery(
          'INSERT INTO departments (name, description) VALUES (?, ?)',
          [name, description]
        );
        console.log(`✅ Created department: ${name}`);
      }
    }

    // Define default users with hashed passwords
    console.log('👤 Checking default users...');
    const users = [
      // Administrative staff
      { username: 'admin', password: 'admin123', full_name: 'System Administrator', role: 'admin', email: 'admin@hospital.com', phone: '+1234567890' },
      { username: 'reception', password: 'Reception123', full_name: 'Receptionist', role: 'receptionist', email: 'reception@hospital.com', phone: '+1234567891' },
      { username: 'manager', password: 'Manager123', full_name: 'System Manager', role: 'manager', email: 'manager@hospital.com', phone: '+1234567892' },
      { username: 'accountant', password: 'Accountant123', full_name: 'Accountant', role: 'accountant', email: 'accountant@hospital.com', phone: '+1234567894' },
      { username: 'labTech', password: 'Labtech123', full_name: 'Lab Technician', role: 'labTech', email: 'labtech@hospital.com', phone: '+1234567895' },
    ];

    for (const user of users) {
      const existingUser = await getOne('SELECT id FROM users WHERE username = ?', [user.username]);

      if (!existingUser) {
        const hashedPassword = await hashPassword(user.password);
        await runQuery(
          `INSERT INTO users (username, password, full_name, role, email, phone, is_active) 
           VALUES (?, ?, ?, ?, ?, ?, 1)`,
          [user.username, hashedPassword, user.full_name, user.role, user.email, user.phone]
        );
        console.log(`✅ Created user: ${user.username} (${user.role})`);
      }
    }

    // Insert role permissions - UPDATED WITH SEPARATED PERMISSIONS
    console.log('🔐 Checking role permissions...');
    const permissions = {
      admin: JSON.stringify({
        dashboard: { view: true, create: true, edit: true, delete: true },
        patients: { view: true, create: true, edit: true, delete: true },
        appointments: { view: true, create: true, edit: true, delete: true },
        rooms: { view: true, create: true, edit: true, delete: true },
        operations: { view: true, create: true, edit: true, delete: true },
        laboratory: { view: true, create: true, edit: true, delete: true },
        billing: { view: true, create: true, edit: true, delete: true },
        hr: { view: true, create: true, edit: true, delete: true },
        reports: { view: true, create: true, edit: true, delete: true },
        settings: { view: true, create: true, edit: true, delete: true }
      }),
      receptionist: JSON.stringify({
        dashboard: { view: true, create: false, edit: false, delete: false },
        patients: { view: true, create: true, edit: true, delete: false },
        appointments: { view: true, create: true, edit: true, delete: true },
        rooms: { view: true, create: false, edit: false, delete: false },
        operations: { view: true, create: false, edit: false, delete: false },
        laboratory: { view: true, create: true, edit: true, delete: false },
        billing: { view: true, create: false, edit: false, delete: false },
        hr: { view: false, create: false, edit: false, delete: false },
        reports: { view: true, create: false, edit: false, delete: false },
        settings: { view: false, create: false, edit: false, delete: false }
      }),
      manager: JSON.stringify({
        dashboard: { view: true, create: false, edit: false, delete: false },
        patients: { view: true, create: true, edit: true, delete: false },
        appointments: { view: true, create: true, edit: true, delete: true },
        rooms: { view: true, create: true, edit: true, delete: true },
        operations: { view: true, create: true, edit: true, delete: true },
        laboratory: { view: true, create: true, edit: true, delete: true },
        billing: { view: true, create: true, edit: true, delete: true },
        hr: { view: true, create: true, edit: true, delete: true },
        reports: { view: true, create: true, edit: true, delete: true },
        settings: { view: true, create: true, edit: true, delete: true }
      }),
      accountant: JSON.stringify({
        dashboard: { view: true, create: false, edit: false, delete: false },
        patients: { view: true, create: false, edit: false, delete: false },
        appointments: { view: true, create: false, edit: false, delete: false },
        rooms: { view: false, create: false, edit: false, delete: false },
        operations: { view: false, create: false, edit: false, delete: false },
        laboratory: { view: false, create: false, edit: false, delete: false },
        billing: { view: true, create: true, edit: true, delete: true },
        hr: { view: true, create: false, edit: false, delete: false },
        reports: { view: true, create: true, edit: true, delete: false },
        settings: { view: false, create: false, edit: false, delete: false }
      }),
      labTech: JSON.stringify({
        dashboard: { view: true, create: false, edit: false, delete: false },
        patients: { view: true, create: false, edit: false, delete: false },
        appointments: { view: false, create: false, edit: false, delete: false },
        rooms: { view: false, create: false, edit: false, delete: false },
        operations: { view: false, create: false, edit: false, delete: false },
        laboratory: { view: true, create: true, edit: true, delete: false },
        billing: { view: false, create: false, edit: false, delete: false },
        hr: { view: false, create: false, edit: false, delete: false },
        reports: { view: true, create: true, edit: true, delete: false },
        settings: { view: false, create: false, edit: false, delete: false }
      })
    };

    for (const [role, permissionData] of Object.entries(permissions)) {
      const existingPermission = await getOne('SELECT id FROM role_permissions WHERE role = ?', [role]);
      if (!existingPermission) {
        await runQuery(
          'INSERT INTO role_permissions (role, permissions) VALUES (?, ?)',
          [role, permissionData]
        );
        console.log(`✅ Created permissions for: ${role}`);
      }
    }

    // Insert sample medical staff (SEPARATE FROM USERS)
    console.log('👨‍⚕️ Creating sample medical staff...');
    const sampleMedicalStaff = [
      // Doctors
      {
        full_name: 'Dr. Emergency',
        staff_type: 'doctor',
        employee_id: 'DOC000',
        license_number: 'MD123456',
        specialization: 'Emergency Medicine',
        department: 'Emergency',
        qualifications: 'MD, Board Certified in Emergency Medicine',
        years_of_experience: 10,
        consultation_fee: 100.00,
        is_available: true,
        available_days: JSON.stringify(['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday']),
        available_time_start: '00:00',
        available_time_end: '23:59',
        max_daily_appointments: 100,
        phone: '+1234567895',
        email: 'dremergency@hospital.com'
      },
      {
        full_name: 'Dr. John Smith',
        staff_type: 'doctor',
        employee_id: 'DOC001',
        license_number: 'MD123456',
        specialization: 'Cardiology',
        department: 'Cardiology',
        qualifications: 'MD, Board Certified in Cardiology',
        years_of_experience: 15,
        consultation_fee: 150.00,
        is_available: true,
        available_days: JSON.stringify(['monday', 'thursday', 'friday']),
        available_time_start: '09:00',
        available_time_end: '17:00',
        max_daily_appointments: 12,
        phone: '+1234567895',
        email: 'drjohn@hospital.com'
      },
      {
        full_name: 'Dr. Sarah Johnson',
        staff_type: 'doctor',
        employee_id: 'DOC002',
        license_number: 'MD123457',
        specialization: 'Pediatrics',
        department: 'Pediatrics',
        qualifications: 'MD, Board Certified in Pediatrics',
        years_of_experience: 12,
        consultation_fee: 120.00,
        is_available: true,
        available_days: JSON.stringify(['monday', 'wednesday', 'friday', 'saturday']),
        available_time_start: '10:00',
        available_time_end: '16:00',
        max_daily_appointments: 10,
        phone: '+1234567896',
        email: 'drsarah@hospital.com'
      },
      // Nurses
      {
        full_name: 'Emily Davis',
        staff_type: 'nurse',
        employee_id: 'NUR001',
        license_number: 'RN123456',
        specialization: 'General Nursing',
        department: 'Emergency',
        qualifications: 'RN, BSN',
        years_of_experience: 8,
        consultation_fee: 50.00,
        is_available: true,
        available_days: JSON.stringify(['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday']),
        available_time_start: '08:00',
        available_time_end: '20:00',
        max_daily_appointments: 15,
        shift: 'morning',
        phone: '+1234567898',
        email: 'emily@hospital.com'
      },
      {
        full_name: 'Robert Wilson',
        staff_type: 'nurse',
        employee_id: 'NUR002',
        license_number: 'RN123457',
        specialization: 'ICU Nursing',
        department: 'ICU',
        qualifications: 'RN, MSN, CCRN',
        years_of_experience: 10,
        consultation_fee: 60.00,
        is_available: true,
        available_days: JSON.stringify(['tuesday', 'wednesday', 'thursday', 'friday', 'saturday']),
        available_time_start: '20:00',
        available_time_end: '08:00',
        max_daily_appointments: 8,
        shift: 'night',
        phone: '+1234567899',
        email: 'robert@hospital.com'
      },
      {
        full_name: 'Lisa Anderson',
        staff_type: 'nurse',
        employee_id: 'NUR003',
        license_number: 'RN123458',
        specialization: 'Pediatric Nursing',
        department: 'Pediatrics',
        qualifications: 'RN, BSN, CPN',
        years_of_experience: 6,
        consultation_fee: 55.00,
        is_available: true,
        available_days: JSON.stringify(['monday', 'wednesday', 'friday']),
        available_time_start: '09:00',
        available_time_end: '17:00',
        max_daily_appointments: 12,
        shift: 'morning',
        phone: '+1234567800',
        email: 'lisa@hospital.com'
      }
    ];

    for (const staff of sampleMedicalStaff) {
      const existingStaff = await getOne('SELECT id FROM medical_staff WHERE employee_id = ?', [staff.employee_id]);
      if (!existingStaff) {
        const columns = Object.keys(staff);
        const values = Object.values(staff);
        const placeholders = columns.map(() => '?').join(', ');

        await runQuery(
          `INSERT INTO medical_staff (${columns.join(', ')}) VALUES (${placeholders})`,
          values
        );
        console.log(`✅ Created medical staff: ${staff.full_name}`);
      }
    }

    // Insert default nurse services
    await insertDefaultNurseServices();

    // Insert default system settings
    console.log('⚙️ Checking system settings...');
    const existingSettings = await getOne('SELECT id FROM system_settings');
    if (!existingSettings) {
      await runQuery(
        `INSERT INTO system_settings 
         (hospital_name, hospital_address, hospital_phone, hospital_email) 
         VALUES (?, ?, ?, ?)`,
        [
          'All Care Hospital',
          'Main Market, Atbara City, River Nile State',
          '+1234567890',
          'info@allcare.com'
        ]
      );
      console.log('✅ System settings configured');
    }

    // Create some sample patients for testing
    console.log('👥 Checking sample patients...');
    const samplePatients = [
      {
        patient_id: 'P001',
        full_name: 'Ahmed Mohammed',
        phone: '+249123456789',
        address: 'Atbara City',
        age: 35,
        gender: 'male',
        type: 'outpatient',
        has_insurance: true,
        insurance_details: 'National Insurance Company - Policy: NIC123456'
      },
      {
        patient_id: 'P002',
        full_name: 'Fatima Hassan',
        phone: '+249123456790',
        address: 'Atbara City',
        age: 28,
        gender: 'female',
        type: 'inpatient',
        has_insurance: false
      },
      {
        patient_id: 'P003',
        full_name: 'Omar Ali',
        phone: '+249123456791',
        address: 'Atbara City',
        age: 45,
        gender: 'male',
        type: 'emergency',
        has_insurance: true,
        insurance_details: 'Global Health Insurance - Policy: GHI789012'
      },
      {
        patient_id: 'P004',
        full_name: 'Aisha Mohammed',
        phone: '+249123456792',
        address: 'Atbara City',
        age: 62,
        gender: 'female',
        type: 'outpatient',
        has_insurance: true,
        insurance_details: 'Senior Care Insurance - Policy: SCI456789'
      }
    ];

    for (const patient of samplePatients) {
      const existingPatient = await getOne('SELECT id FROM patients WHERE patient_id = ?', [patient.patient_id]);
      if (!existingPatient) {
        await runQuery(
          `INSERT INTO patients (patient_id, full_name, phone, address, age, gender, type, has_insurance, insurance_details) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
          [
            patient.patient_id,
            patient.full_name,
            patient.phone,
            patient.address,
            patient.age,
            patient.gender,
            patient.type,
            patient.has_insurance,
            patient.insurance_details
          ]
        );
        console.log(`✅ Created patient: ${patient.full_name}`);
      }
    }

    console.log('🎉 Default data check completed successfully');

    // Show comprehensive summary
    const deptCount = await getQuery('SELECT COUNT(*) as count FROM departments');
    const userCount = await getQuery('SELECT COUNT(*) as count FROM users');
    const medicalStaffCount = await getQuery('SELECT COUNT(*) as count FROM medical_staff');
    const patientCount = await getQuery('SELECT COUNT(*) as count FROM patients');
    const nurseServicesCount = await getQuery('SELECT COUNT(*) as count FROM nurse_services');

    console.log('\n📊 Database Summary:');
    console.log(`   Departments: ${deptCount[0].count}`);
    console.log(`   Users: ${userCount[0].count}`);
    console.log(`   Medical Staff: ${medicalStaffCount[0].count}`);
    console.log(`   Patients: ${patientCount[0].count}`);
    console.log(`   Nurse Services: ${nurseServicesCount[0].count}`);

    console.log('\n🔑 Default Logins:');
    console.log('   Admin: admin / admin123');
    console.log('   Reception: reception / Reception123');
    console.log('   Accountant: accountant / Accountant123');
    console.log('   Lab Tech: labTech / Labtech123');

    console.log('\n💉 Default Nurse Services:');
    const services = await getQuery('SELECT service_name, base_fee, duration_minutes FROM nurse_services WHERE is_active = 1');
    services.forEach(service => {
      console.log(`   ${service.service_name}: ${service.base_fee} SDG (${service.duration_minutes} mins)`);
    });

  } catch (error) {
    console.error('❌ Error inserting default data:', error);
    throw error;
  }
};

// Close database connection gracefully
process.on('SIGINT', () => {
  console.log('Closing database connection...');
  db.close((err) => {
    if (err) {
      console.error('Error closing database:', err.message);
    } else {
      console.log('Database connection closed.');
    }
    process.exit(0);
  });
});

module.exports = {
  db,
  runQuery,
  getQuery,
  getOne,
  getDb,
  beginTransaction,
  commitTransaction,
  rollbackTransaction,
  withTransaction,
  initDatabase
};