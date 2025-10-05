const sqlite3 = require('sqlite3').verbose();
const path = require('path');

const dbPath = path.join(__dirname, '..', 'hospital_management.db');
const pool = new sqlite3.Database(dbPath, (err) => {
  if (err) {
    console.error('Error opening database:', err.message);
  } else {
    console.log('Connected to SQLite database.');
  }
});

// Helper functions for SQLite
const runQuery = (sql, params = []) => {
  return new Promise((resolve, reject) => {
    pool.run(sql, params, function(err) {
      if (err) {
        reject(err);
      } else {
        resolve({ id: this.lastID, changes: this.changes });
      }
    });
  });
};

const getQuery = (sql, params = []) => {
  return new Promise((resolve, reject) => {
    pool.all(sql, params, (err, rows) => {
      if (err) {
        reject(err);
      } else {
        resolve(rows);
      }
    });
  });
};

const getOne = (sql, params = []) => {
  return new Promise((resolve, reject) => {
    pool.get(sql, params, (err, row) => {
      if (err) {
        reject(err);
      } else {
        resolve(row);
      }
    });
  });
};

// Initialize database tables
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
        last_login DATETIME
      )
    `);
    console.log('✅ Users table created');

    // Departments table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS departments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT,
        is_active BOOLEAN DEFAULT 1
      )
    `);
    console.log('✅ Departments table created');

    // Role permissions table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS role_permissions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        role TEXT CHECK(role IN ('admin', 'receptionist', 'manager', 'labTech', 'accountant')) NOT NULL,
        permissions TEXT NOT NULL
      )
    `);
    console.log('✅ Role permissions table created');

    // Patients table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS patients (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_id TEXT UNIQUE NOT NULL,
        full_name TEXT NOT NULL,
        phone TEXT NOT NULL,
        address TEXT NOT NULL,
        age INTEGER NOT NULL,
        type TEXT CHECK(type IN ('inpatient', 'outpatient', 'emergency')) NOT NULL,
        symptoms TEXT,
        medical_history TEXT,
        insurance_details TEXT,
        emergency_contacts TEXT,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME
      )
    `);
    console.log('✅ Patients table created');

    // Rooms table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS rooms (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        room_number TEXT UNIQUE NOT NULL,
        room_type TEXT NOT NULL,
        bed_count INTEGER NOT NULL,
        available_beds INTEGER NOT NULL,
        features TEXT,
        is_available BOOLEAN DEFAULT 1,
        department_id INTEGER
      )
    `);
    console.log('✅ Rooms table created');

    // Appointments table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS appointments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_id INTEGER NOT NULL,
        doctor_id INTEGER NOT NULL,
        room_id INTEGER,
        appointment_date DATETIME NOT NULL,
        duration INTEGER DEFAULT 20,
        reason TEXT,
        status TEXT CHECK(status IN ('scheduled', 'completed', 'cancelled', 'noShow')) DEFAULT 'scheduled',
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME
      )
    `);
    console.log('✅ Appointments table created');

    // Lab test types table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS lab_test_types (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        description TEXT,
        price REAL NOT NULL,
        normal_range TEXT,
        is_active BOOLEAN DEFAULT 1
      )
    `);
    console.log('✅ Lab test types table created');

    // Lab tests table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS lab_tests (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_id INTEGER NOT NULL,
        test_type_id INTEGER NOT NULL,
        requested_by_id INTEGER NOT NULL,
        performed_by_id INTEGER,
        request_date DATETIME DEFAULT CURRENT_TIMESTAMP,
        completion_date DATETIME,
        result TEXT,
        status TEXT CHECK(status IN ('pending', 'inProgress', 'completed', 'cancelled')) DEFAULT 'pending',
        notes TEXT
      )
    `);
    console.log('✅ Lab tests table created');

    // Billing table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS billing (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_id INTEGER NOT NULL,
        total_amount REAL NOT NULL,
        paid_amount REAL DEFAULT 0,
        billing_date DATETIME DEFAULT CURRENT_TIMESTAMP,
        payment_date DATETIME,
        payment_method TEXT CHECK(payment_method IN ('cash', 'onlineBanking')) DEFAULT 'cash',
        payment_reference TEXT,
        is_paid BOOLEAN DEFAULT 0
      )
    `);
    console.log('✅ Billing table created');

    // Billing items table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS billing_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        billing_id INTEGER NOT NULL,
        description TEXT NOT NULL,
        quantity REAL NOT NULL,
        unit_price REAL NOT NULL,
        total_price REAL NOT NULL
      )
    `);
    console.log('✅ Billing items table created');

    // Employees table (extends users)
    await runQuery(`
      CREATE TABLE IF NOT EXISTS employees (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        qualification TEXT,
        salary REAL,
        hire_date DATE,
        preferred_shift TEXT CHECK(preferred_shift IN ('morning', 'evening', 'night')) DEFAULT 'morning'
      )
    `);
    console.log('✅ Employees table created');

    // Attendance table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS attendance (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        employee_id INTEGER NOT NULL,
        date DATE NOT NULL,
        shift TEXT CHECK(shift IN ('morning', 'evening', 'night')) NOT NULL,
        check_in DATETIME NOT NULL,
        check_out DATETIME,
        status TEXT CHECK(status IN ('present', 'absent', 'late', 'leave')) DEFAULT 'present',
        notes TEXT
      )
    `);
    console.log('✅ Attendance table created');

    // System settings table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS system_settings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        hospital_name TEXT NOT NULL,
        hospital_address TEXT NOT NULL,
        hospital_phone TEXT NOT NULL,
        hospital_email TEXT NOT NULL,
        working_hours TEXT NOT NULL,
        billing_settings TEXT NOT NULL,
        lab_settings TEXT NOT NULL,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
      )
    `);
    console.log('✅ System settings table created');

    console.log('🎉 All database tables initialized successfully');
  } catch (error) {
    console.error('❌ Database initialization error:', error);
    throw error; // Re-throw to handle in calling function
  }
};

module.exports = { pool, runQuery, getQuery, getOne, initDatabase };