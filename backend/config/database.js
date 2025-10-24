// // config/database.js
// const sqlite3 = require('sqlite3').verbose();
// const path = require('path');
// const bcrypt = require('bcrypt');

// const dbPath = path.join(__dirname, '..', 'hospital_management.db');

// // Create the database instance
// const db = new sqlite3.Database(dbPath, (err) => {
//   if (err) {
//     console.error('Error opening database:', err.message);
//   } else {
//     console.log('Connected to SQLite database.');

//     // Enable foreign keys and better concurrency handling
//     db.run('PRAGMA foreign_keys = ON');
//     db.run('PRAGMA journal_mode = WAL');
//     db.run('PRAGMA busy_timeout = 5000');
//   }
// });

// // Enhanced helper functions with better error handling
// const runQuery = (sql, params = []) => {
//   return new Promise((resolve, reject) => {
//     console.log('📝 Executing query:', sql);
//     console.log('📝 With params:', params);
    
//     db.run(sql, params, function (err) {
//       if (err) {
//         console.error('❌ Database run error:', err);
//         console.error('❌ SQL:', sql);
//         console.error('❌ Params:', params);
//         reject(err);
//       } else {
//         console.log('✅ Database run successful - lastID:', this.lastID, 'changes:', this.changes);
//         resolve({ 
//           id: this.lastID, 
//           lastID: this.lastID,
//           changes: this.changes 
//         });
//       }
//     });
//   });
// };

// const getQuery = (sql, params = []) => {
//   return new Promise((resolve, reject) => {
//     db.all(sql, params, (err, rows) => {
//       if (err) {
//         console.error('❌ Database getQuery error:', err);
//         reject(err);
//       } else {
//         resolve(rows);
//       }
//     });
//   });
// };

// const getOne = (sql, params = []) => {
//   return new Promise((resolve, reject) => {
//     db.get(sql, params, (err, row) => {
//       if (err) {
//         console.error('❌ Database getOne error:', err);
//         reject(err);
//       } else {
//         resolve(row);
//       }
//     });
//   });
// };

// // Enhanced transaction support
// const beginTransaction = () => {
//   return runQuery('BEGIN TRANSACTION');
// };

// const commitTransaction = () => {
//   return runQuery('COMMIT');
// };

// const rollbackTransaction = () => {
//   return runQuery('ROLLBACK');
// };

// // Database instance getter
// const getDb = () => {
//   return Promise.resolve(db);
// };

// // Initialize database tables
// const initDatabase = async () => {
//   try {
//     console.log('Creating database tables...');

//     // Users table
//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS users (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         username TEXT UNIQUE NOT NULL,
//         password TEXT NOT NULL,
//         full_name TEXT NOT NULL,
//         role TEXT CHECK(role IN ('admin', 'receptionist', 'manager', 'labTech', 'accountant', 'doctor', 'nurse')) NOT NULL,
//         phone TEXT,
//         email TEXT,
//         department_id INTEGER,
//         is_active BOOLEAN DEFAULT 1,
//         created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
//         last_login DATETIME
//       )
//     `);
//     console.log('✅ Users table created');

//     // Medical Professionals tables
//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS doctors (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         user_id INTEGER NOT NULL,
//         license_number TEXT UNIQUE NOT NULL,
//         specialization TEXT NOT NULL,
//         qualifications TEXT,
//         years_of_experience INTEGER DEFAULT 0,
//         consultation_fee REAL DEFAULT 0,
//         is_available BOOLEAN DEFAULT 1,
//         available_days TEXT DEFAULT '["monday","tuesday","wednesday","thursday","friday"]',
//         available_time_start TIME DEFAULT '09:00',
//         available_time_end TIME DEFAULT '17:00',
//         max_daily_appointments INTEGER DEFAULT 8,
//         rating REAL DEFAULT 0.0,
//         total_appointments INTEGER DEFAULT 0,
//         FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
//       )
//     `);
//     console.log('✅ Doctors table created');

//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS nurses (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         user_id INTEGER NOT NULL,
//         license_number TEXT UNIQUE NOT NULL,
//         department TEXT NOT NULL,
//         qualifications TEXT,
//         years_of_experience INTEGER DEFAULT 0,
//         shift TEXT CHECK(shift IN ('morning', 'evening', 'night')) DEFAULT 'morning',
//         is_available BOOLEAN DEFAULT 1,
//         FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
//       )
//     `);
//     console.log('✅ Nurses table created');

//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS anesthesiologists (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         user_id INTEGER NOT NULL,
//         license_number TEXT UNIQUE NOT NULL,
//         specialization TEXT,
//         qualifications TEXT,
//         years_of_experience INTEGER DEFAULT 0,
//         is_available BOOLEAN DEFAULT 1,
//         FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
//       )
//     `);
//     console.log('✅ Anesthesiologists table created');

//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS technicians (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         user_id INTEGER NOT NULL,
//         employee_id TEXT UNIQUE NOT NULL,
//         department TEXT NOT NULL,
//         specialization TEXT,
//         qualifications TEXT,
//         years_of_experience INTEGER DEFAULT 0,
//         is_available BOOLEAN DEFAULT 1,
//         FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
//       )
//     `);
//     console.log('✅ Technicians table created');

//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS medical_assistants (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         user_id INTEGER NOT NULL,
//         employee_id TEXT UNIQUE NOT NULL,
//         department TEXT NOT NULL,
//         qualifications TEXT,
//         years_of_experience INTEGER DEFAULT 0,
//         is_available BOOLEAN DEFAULT 1,
//         FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
//       )
//     `);
//     console.log('✅ Medical Assistants table created');

//     // Departments table
//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS departments (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         name TEXT NOT NULL,
//         description TEXT,
//         is_active BOOLEAN DEFAULT 1
//       )
//     `);
//     console.log('✅ Departments table created');

//     // Role permissions table
//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS role_permissions (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         role TEXT CHECK(role IN ('admin', 'receptionist', 'manager', 'labTech', 'accountant', 'doctor', 'nurse')) NOT NULL,
//         permissions TEXT NOT NULL
//       )
//     `);
//     console.log('✅ Role permissions table created');

//     // Patients table with emergency contact and insurance
//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS patients (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         patient_id TEXT UNIQUE NOT NULL,
//         full_name TEXT NOT NULL,
//         phone TEXT NOT NULL,
//         address TEXT NOT NULL,
//         age INTEGER NOT NULL CHECK(age >= 0 AND age <= 150),
//         gender TEXT CHECK(gender IN ('male', 'female', 'other')) NOT NULL,
//         blood_type TEXT,
//         type TEXT CHECK(type IN ('inpatient', 'outpatient', 'emergency')) NOT NULL,
//         symptoms TEXT,
//         medical_history TEXT,
//         insurance_details TEXT,
//         emergency_contacts TEXT,
//         created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
//         updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
//         CONSTRAINT unique_patient_id UNIQUE (patient_id)
//       )
//     `);
//     await runQuery(`CREATE INDEX IF NOT EXISTS idx_patient_id ON patients(patient_id)`);
//     console.log('✅ Patients table created');

//     // Rooms table with pricing
//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS rooms (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         room_number TEXT UNIQUE NOT NULL,
//         room_type TEXT CHECK(room_type IN ('general', 'private', 'icu', 'emergency', 'operation')) NOT NULL,
//         bed_count INTEGER NOT NULL,
//         available_beds INTEGER NOT NULL,
//         price_per_day REAL DEFAULT 0,
//         features TEXT,
//         is_available BOOLEAN DEFAULT 1,
//         department_id INTEGER
//       )
//     `);
//     console.log('✅ Rooms table created');

//     // Admissions table for patient room assignments
//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS admissions (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         patient_id INTEGER NOT NULL,
//         room_id INTEGER NOT NULL,
//         admission_date DATETIME NOT NULL,
//         expected_discharge_date DATETIME,
//         actual_discharge_date DATETIME,
//         reason TEXT,
//         status TEXT CHECK(status IN ('admitted', 'discharged', 'transferred')) DEFAULT 'admitted',
//         notes TEXT,
//         admitted_by_id INTEGER NOT NULL,
//         created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
//         FOREIGN KEY (patient_id) REFERENCES patients(id),
//         FOREIGN KEY (room_id) REFERENCES rooms(id),
//         FOREIGN KEY (admitted_by_id) REFERENCES users(id)
//       )
//     `);
//     console.log('✅ Admissions table created');

//     // Appointments table with all required columns
//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS appointments (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         patient_id INTEGER NOT NULL,
//         doctor_id INTEGER NOT NULL,
//         appointment_date DATE NOT NULL,
//         type TEXT CHECK(type IN ('consultation', 'checkup', 'follow_up', 'emergency', 'surgery', 'lab_test')) DEFAULT 'consultation',
//         reason TEXT NOT NULL,
//         is_emergency BOOLEAN DEFAULT 0,
//         notes TEXT,
//         status TEXT CHECK(status IN ('scheduled', 'completed', 'cancelled', 'noShow')) DEFAULT 'scheduled',
//         created_by_id INTEGER NOT NULL,
//         created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
//         updated_at DATETIME,
//         FOREIGN KEY (patient_id) REFERENCES patients(id),
//         FOREIGN KEY (doctor_id) REFERENCES doctors(id),
//         FOREIGN KEY (created_by_id) REFERENCES users(id)
//       )
//     `);
//     console.log('✅ Appointments table created');

//     // Nurse Consultations table
//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS nurse_consultations (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         patient_id INTEGER NOT NULL,
//         nurse_id INTEGER NOT NULL,
//         consultation_date DATETIME NOT NULL,
//         vital_signs TEXT,
//         symptoms TEXT,
//         assessment TEXT,
//         recommendations TEXT,
//         referred_to_doctor BOOLEAN DEFAULT 0,
//         status TEXT CHECK(status IN ('completed', 'pending', 'referred')) DEFAULT 'completed',
//         created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
//         FOREIGN KEY (patient_id) REFERENCES patients(id),
//         FOREIGN KEY (nurse_id) REFERENCES users(id)
//       )
//     `);
//     console.log('✅ Nurse consultations table created');

//     // Operations table
//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS operations (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         patient_id INTEGER NOT NULL,
//         operation_name TEXT NOT NULL,
//         description TEXT,
//         surgeon_id INTEGER NOT NULL,
//         assistant_doctor_id INTEGER,
//         room_id INTEGER NOT NULL,
//         scheduled_date DATETIME NOT NULL,
//         estimated_duration INTEGER,
//         actual_duration INTEGER,
//         status TEXT CHECK(status IN ('scheduled', 'in_progress', 'completed', 'cancelled')) DEFAULT 'scheduled',
//         pre_op_notes TEXT,
//         post_op_notes TEXT,
//         complications TEXT,
//         created_by_id INTEGER NOT NULL,
//         created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
//         updated_at DATETIME,
//         FOREIGN KEY (patient_id) REFERENCES patients(id),
//         FOREIGN KEY (surgeon_id) REFERENCES users(id),
//         FOREIGN KEY (assistant_doctor_id) REFERENCES users(id),
//         FOREIGN KEY (room_id) REFERENCES rooms(id),
//         FOREIGN KEY (created_by_id) REFERENCES users(id)
//       )
//     `);
//     console.log('✅ Operations table created');

//     // Lab test types table
//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS lab_test_types (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         name TEXT NOT NULL,
//         category TEXT NOT NULL,
//         description TEXT,
//         price REAL NOT NULL,
//         normal_range TEXT,
//         turnaround_time INTEGER,
//         is_active BOOLEAN DEFAULT 1
//       )
//     `);
//     console.log('✅ Lab test types table created');

//     // Lab tests table
//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS lab_tests (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         patient_id INTEGER NOT NULL,
//         test_type_id INTEGER NOT NULL,
//         requested_by_id INTEGER NOT NULL,
//         performed_by_id INTEGER,
//         request_date DATETIME DEFAULT CURRENT_TIMESTAMP,
//         completion_date DATETIME,
//         sample_collected_date DATETIME,
//         result TEXT,
//         normal_range TEXT,
//         units TEXT,
//         status TEXT CHECK(status IN ('requested', 'sample_collected', 'in_progress', 'completed', 'cancelled')) DEFAULT 'requested',
//         notes TEXT,
//         priority TEXT CHECK(priority IN ('routine', 'urgent', 'stat')) DEFAULT 'routine',
//         FOREIGN KEY (patient_id) REFERENCES patients(id),
//         FOREIGN KEY (test_type_id) REFERENCES lab_test_types(id),
//         FOREIGN KEY (requested_by_id) REFERENCES users(id),
//         FOREIGN KEY (performed_by_id) REFERENCES users(id)
//       )
//     `);
//     console.log('✅ Lab tests table created');

//     // Service types table
//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS service_types (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         name TEXT NOT NULL,
//         category TEXT CHECK(category IN ('consultation', 'procedure', 'test', 'room', 'medication', 'other')) NOT NULL,
//         description TEXT,
//         default_price REAL NOT NULL,
//         is_active BOOLEAN DEFAULT 1
//       )
//     `);
//     console.log('✅ Service types table created');

//     // Billing table
//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS billing (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         patient_id INTEGER NOT NULL,
//         bill_number TEXT UNIQUE NOT NULL,
//         bill_date DATETIME DEFAULT CURRENT_TIMESTAMP,
//         due_date DATETIME,
//         total_amount REAL NOT NULL,
//         discount_amount REAL DEFAULT 0,
//         tax_amount REAL DEFAULT 0,
//         final_amount REAL NOT NULL,
//         paid_amount REAL DEFAULT 0,
//         balance_amount REAL GENERATED ALWAYS AS (final_amount - paid_amount) VIRTUAL,
//         payment_status TEXT CHECK(payment_status IN ('pending', 'partial', 'paid', 'overdue')) DEFAULT 'pending',
//         payment_date DATETIME,
//         payment_method TEXT CHECK(payment_method IN ('cash', 'card', 'insurance', 'online')) DEFAULT 'cash',
//         payment_reference TEXT,
//         insurance_claim_number TEXT,
//         created_by_id INTEGER NOT NULL,
//         notes TEXT,
//         FOREIGN KEY (patient_id) REFERENCES patients(id),
//         FOREIGN KEY (created_by_id) REFERENCES users(id)
//       )
//     `);
//     console.log('✅ Billing table created');

//     // Billing items table
//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS billing_items (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         billing_id INTEGER NOT NULL,
//         service_type TEXT NOT NULL,
//         service_id INTEGER,
//         service_name TEXT NOT NULL,
//         description TEXT,
//         quantity REAL NOT NULL DEFAULT 1,
//         unit_price REAL NOT NULL,
//         total_price REAL NOT NULL,
//         FOREIGN KEY (billing_id) REFERENCES billing(id) ON DELETE CASCADE
//       )
//     `);
//     console.log('✅ Billing items table created');

//     // Payments table
//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS payments (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         billing_id INTEGER NOT NULL,
//         patient_id INTEGER NOT NULL,
//         amount REAL NOT NULL,
//         payment_date DATETIME DEFAULT CURRENT_TIMESTAMP,
//         payment_method TEXT CHECK(payment_method IN ('cash', 'card', 'insurance', 'online')) NOT NULL,
//         reference_number TEXT,
//         received_by_id INTEGER NOT NULL,
//         notes TEXT,
//         FOREIGN KEY (billing_id) REFERENCES billing(id),
//         FOREIGN KEY (patient_id) REFERENCES patients(id),
//         FOREIGN KEY (received_by_id) REFERENCES users(id)
//       )
//     `);
//     console.log('✅ Payments table created');

//     // Receipts table
//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS receipts (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         receipt_number TEXT UNIQUE NOT NULL,
//         payment_id INTEGER NOT NULL,
//         patient_id INTEGER NOT NULL,
//         amount REAL NOT NULL,
//         issued_date DATETIME DEFAULT CURRENT_TIMESTAMP,
//         issued_by_id INTEGER NOT NULL,
//         notes TEXT,
//         FOREIGN KEY (payment_id) REFERENCES payments(id),
//         FOREIGN KEY (patient_id) REFERENCES patients(id),
//         FOREIGN KEY (issued_by_id) REFERENCES users(id)
//       )
//     `);
//     console.log('✅ Receipts table created');

//     // Employees table
//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS employees (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         user_id INTEGER NOT NULL,
//         qualification TEXT,
//         salary REAL,
//         hire_date DATE,
//         preferred_shift TEXT CHECK(preferred_shift IN ('morning', 'evening', 'night')) DEFAULT 'morning'
//       )
//     `);
//     console.log('✅ Employees table created');

//     // Attendance table
//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS attendance (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         employee_id INTEGER NOT NULL,
//         date DATE NOT NULL,
//         shift TEXT CHECK(shift IN ('morning', 'evening', 'night')) NOT NULL,
//         check_in DATETIME NOT NULL,
//         check_out DATETIME,
//         status TEXT CHECK(status IN ('present', 'absent', 'late', 'leave')) DEFAULT 'present',
//         notes TEXT
//       )
//     `);
//     console.log('✅ Attendance table created');

//     // System settings table
//     await runQuery(`
//       CREATE TABLE IF NOT EXISTS system_settings (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         hospital_name TEXT NOT NULL,
//         hospital_address TEXT NOT NULL,
//         hospital_phone TEXT NOT NULL,
//         hospital_email TEXT NOT NULL,
//         working_hours TEXT NOT NULL,
//         billing_settings TEXT NOT NULL,
//         lab_settings TEXT NOT NULL,
//         updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
//       )
//     `);
//     console.log('✅ System settings table created');

//     console.log('🎉 All database tables initialized successfully');

//     // Insert default data
//     await insertDefaultData();
//   } catch (error) {
//     console.error('❌ Database initialization error:', error);
//     throw error;
//   }
// };

// // Hash password function
// const hashPassword = async (password) => {
//   const saltRounds = 10;
//   return await bcrypt.hash(password, saltRounds);
// };

// // Insert comprehensive default data
// const insertDefaultData = async () => {
//   try {
//     console.log('📝 Checking and inserting default data...');

//     // Insert default departments (only if they don't exist)
//     console.log('📝 Checking departments...');
//     const departments = [
//       ['Cardiology', 'Heart and cardiovascular diseases'],
//       ['Pediatrics', 'Medical care for infants, children, and adolescents'],
//       ['Surgery', 'Surgical procedures and operations'],
//       ['Orthopedics', 'Bones, joints, and musculoskeletal system'],
//       ['Neurology', 'Nervous system disorders'],
//       ['Radiology', 'Medical imaging and diagnosis'],
//       ['Laboratory', 'Medical tests and analysis'],
//       ['Emergency', 'Emergency medical care'],
//       ['Pharmacy', 'Medication dispensing and management'],
//       ['Administration', 'Hospital administration and management']
//     ];

//     for (const [name, description] of departments) {
//       const existingDept = await getOne('SELECT id FROM departments WHERE name = ?', [name]);
//       if (!existingDept) {
//         await runQuery(
//           'INSERT INTO departments (name, description) VALUES (?, ?)',
//           [name, description]
//         );
//         console.log(`✅ Created department: ${name}`);
//       } else {
//         console.log(`✅ Department already exists: ${name}`);
//       }
//     }

//     // Define comprehensive default users with hashed passwords
//     console.log('👤 Checking default users...');
//     const users = [
//       // Administrative staff
//       { username: 'admin', password: 'admin123', full_name: 'System Administrator', role: 'admin', email: 'admin@hospital.com', phone: '+1234567890' },
//       { username: 'reception', password: 'Reception123', full_name: 'Receptionist User', role: 'receptionist', email: 'reception@hospital.com', phone: '+1234567891' },
//       { username: 'manager', password: 'Manager123', full_name: 'System Manager', role: 'manager', email: 'manager@hospital.com', phone: '+1234567892' },
//       { username: 'labtech', password: 'Labtech123', full_name: 'Lab Technician', role: 'labTech', email: 'labtech@hospital.com', phone: '+1234567893' },
//       { username: 'accountant', password: 'Accountant123', full_name: 'Accountant', role: 'accountant', email: 'accountant@hospital.com', phone: '+1234567894' },
      
//       // Medical doctors
//       { username: 'drjohn', password: 'Doctor123', full_name: 'Dr. John Smith', role: 'doctor', email: 'drjohn@hospital.com', phone: '+1234567895' },
//       { username: 'drsarah', password: 'Doctor123', full_name: 'Dr. Sarah Johnson', role: 'doctor', email: 'drsarah@hospital.com', phone: '+1234567896' },
//       { username: 'drmichael', password: 'Doctor123', full_name: 'Dr. Michael Chen', role: 'doctor', email: 'drmichael@hospital.com', phone: '+1234567897' },
      
//       // Nursing staff
//       { username: 'nurseemily', password: 'Nurse123', full_name: 'Emily Davis', role: 'nurse', email: 'emily@hospital.com', phone: '+1234567898' },
//       { username: 'nurserobert', password: 'Nurse123', full_name: 'Robert Wilson', role: 'nurse', email: 'robert@hospital.com', phone: '+1234567899' },
      
//       // Specialized medical staff
//       { username: 'anestdavid', password: 'Doctor123', full_name: 'Dr. David Brown', role: 'doctor', email: 'david@hospital.com', phone: '+1234567800' },
//       { username: 'techjames', password: 'Tech123', full_name: 'James Miller', role: 'labTech', email: 'james@hospital.com', phone: '+1234567801' },
//       { username: 'assistlisa', password: 'Assistant123', full_name: 'Lisa Garcia', role: 'nurse', email: 'lisa@hospital.com', phone: '+1234567802' }
//     ];

//     for (const user of users) {
//       const existingUser = await getOne('SELECT id FROM users WHERE username = ?', [user.username]);
      
//       if (!existingUser) {
//         const hashedPassword = await hashPassword(user.password);
//         const result = await runQuery(
//           `INSERT INTO users (username, password, full_name, role, email, phone, is_active) 
//            VALUES (?, ?, ?, ?, ?, ?, 1)`,
//           [user.username, hashedPassword, user.full_name, user.role, user.email, user.phone]
//         );
        
//         console.log(`✅ Created user: ${user.username} with ID: ${result.lastID}`);
        
//         // Create professional records only for new users
//         await createProfessionalRecords(user, result.lastID);
//       } else {
//         console.log(`✅ User already exists: ${user.username}`);
//       }
//     }

//     // Insert role permissions (only if they don't exist)
//     console.log('🔐 Checking role permissions...');
//     const permissions = {
//       admin: {
//         dashboard: { view: true, create: true, edit: true, delete: true },
//         patients: { view: true, create: true, edit: true, delete: true },
//         appointments: { view: true, create: true, edit: true, delete: true },
//         rooms: { view: true, create: true, edit: true, delete: true },
//         operations: { view: true, create: true, edit: true, delete: true },
//         laboratory: { view: true, create: true, edit: true, delete: true },
//         billing: { view: true, create: true, edit: true, delete: true },
//         hr: { view: true, create: true, edit: true, delete: true },
//         reports: { view: true, create: true, edit: true, delete: true },
//         settings: { view: true, create: true, edit: true, delete: true }
//       },
//       receptionist: {
//         dashboard: { view: true, create: false, edit: false, delete: false },
//         patients: { view: true, create: true, edit: true, delete: false },
//         appointments: { view: true, create: true, edit: true, delete: true },
//         rooms: { view: true, create: false, edit: false, delete: false },
//         operations: { view: false, create: false, edit: false, delete: false },
//         laboratory: { view: false, create: false, edit: false, delete: false },
//         billing: { view: false, create: false, edit: false, delete: false },
//         hr: { view: false, create: false, edit: false, delete: false },
//         reports: { view: true, create: false, edit: false, delete: false },
//         settings: { view: false, create: false, edit: false, delete: false }
//       },
//       manager: {
//         dashboard: { view: true, create: false, edit: false, delete: false },
//         patients: { view: true, create: true, edit: true, delete: false },
//         appointments: { view: true, create: true, edit: true, delete: true },
//         rooms: { view: true, create: true, edit: true, delete: true },
//         operations: { view: true, create: true, edit: true, delete: true },
//         laboratory: { view: true, create: true, edit: true, delete: true },
//         billing: { view: true, create: true, edit: true, delete: true },
//         hr: { view: true, create: true, edit: true, delete: true },
//         reports: { view: true, create: true, edit: true, delete: true },
//         settings: { view: true, create: true, edit: true, delete: true }
//       },
//       labTech: {
//         dashboard: { view: true, create: false, edit: false, delete: false },
//         patients: { view: true, create: false, edit: false, delete: false },
//         appointments: { view: false, create: false, edit: false, delete: false },
//         rooms: { view: false, create: false, edit: false, delete: false },
//         operations: { view: false, create: false, edit: false, delete: false },
//         laboratory: { view: true, create: true, edit: true, delete: false },
//         billing: { view: false, create: false, edit: false, delete: false },
//         hr: { view: false, create: false, edit: false, delete: false },
//         reports: { view: true, create: true, edit: true, delete: false },
//         settings: { view: false, create: false, edit: false, delete: false }
//       },
//       accountant: {
//         dashboard: { view: true, create: false, edit: false, delete: false },
//         patients: { view: true, create: false, edit: false, delete: false },
//         appointments: { view: false, create: false, edit: false, delete: false },
//         rooms: { view: false, create: false, edit: false, delete: false },
//         operations: { view: false, create: false, edit: false, delete: false },
//         laboratory: { view: false, create: false, edit: false, delete: false },
//         billing: { view: true, create: true, edit: true, delete: true },
//         hr: { view: true, create: false, edit: false, delete: false },
//         reports: { view: true, create: true, edit: true, delete: false },
//         settings: { view: false, create: false, edit: false, delete: false }
//       },
//       doctor: {
//         dashboard: { view: true, create: false, edit: false, delete: false },
//         patients: { view: true, create: true, edit: true, delete: false },
//         appointments: { view: true, create: true, edit: true, delete: true },
//         rooms: { view: true, create: false, edit: false, delete: false },
//         operations: { view: true, create: true, edit: true, delete: false },
//         laboratory: { view: true, create: true, edit: true, delete: false },
//         billing: { view: false, create: false, edit: false, delete: false },
//         hr: { view: false, create: false, edit: false, delete: false },
//         reports: { view: true, create: false, edit: false, delete: false },
//         settings: { view: false, create: false, edit: false, delete: false }
//       },
//       nurse: {
//         dashboard: { view: true, create: false, edit: false, delete: false },
//         patients: { view: true, create: true, edit: true, delete: false },
//         appointments: { view: true, create: false, edit: false, delete: false },
//         rooms: { view: true, create: false, edit: false, delete: false },
//         operations: { view: true, create: false, edit: false, delete: false },
//         laboratory: { view: false, create: false, edit: false, delete: false },
//         billing: { view: false, create: false, edit: false, delete: false },
//         hr: { view: false, create: false, edit: false, delete: false },
//         reports: { view: true, create: false, edit: false, delete: false },
//         settings: { view: false, create: false, edit: false, delete: false }
//       }
//     };

//     for (const [role, permissionData] of Object.entries(permissions)) {
//       const existingPermission = await getOne('SELECT id FROM role_permissions WHERE role = ?', [role]);
//       if (!existingPermission) {
//         await runQuery(
//           'INSERT INTO role_permissions (role, permissions) VALUES (?, ?)',
//           [role, JSON.stringify(permissionData)]
//         );
//         console.log(`✅ Created permissions for: ${role}`);
//       } else {
//         console.log(`✅ Permissions already exist for: ${role}`);
//       }
//     }

//     // Insert default system settings (only if they don't exist)
//     console.log('⚙️ Checking system settings...');
//     const existingSettings = await getOne('SELECT id FROM system_settings');
//     if (!existingSettings) {
//       const systemSettings = {
//         hospitalName: 'All Care Hospital',
//         hospitalAddress: 'Main Market, Atbara City, River Nile State',
//         hospitalPhone: '+1234567890',
//         hospitalEmail: 'info@allcare.com',
//         workingHours: {
//           morning: { start: '08:00', end: '16:00' },
//           evening: { start: '16:00', end: '00:00' },
//           night: { start: '00:00', end: '08:00' }
//         },
//         billingSettings: {
//           taxRate: 0.0,
//           currency: 'SDG',
//           paymentMethods: ['cash', 'online_banking']
//         },
//         labSettings: {
//           resultTime: 24,
//           urgentTime: 4,
//           normalRanges: {}
//         }
//       };

//       await runQuery(
//         `INSERT INTO system_settings 
//          (hospital_name, hospital_address, hospital_phone, hospital_email, working_hours, billing_settings, lab_settings) 
//          VALUES (?, ?, ?, ?, ?, ?, ?)`,
//         [
//           systemSettings.hospitalName,
//           systemSettings.hospitalAddress,
//           systemSettings.hospitalPhone,
//           systemSettings.hospitalEmail,
//           JSON.stringify(systemSettings.workingHours),
//           JSON.stringify(systemSettings.billingSettings),
//           JSON.stringify(systemSettings.labSettings)
//         ]
//       );
//       console.log('✅ System settings configured');
//     } else {
//       console.log('✅ System settings already exist');
//     }

//     // Create some sample patients for testing (only if they don't exist)
//     console.log('👥 Checking sample patients...');
//     const samplePatients = [
//       { patient_id: 'p251022001', full_name: 'Ahmed Mohammed', phone: '+249123456789', address: 'Atbara City', age: 35, gender: 'male', type: 'outpatient' },
//       { patient_id: 'p251022002', full_name: 'Fatima Hassan', phone: '+249123456790', address: 'Atbara City', age: 28, gender: 'female', type: 'inpatient' },
//       { patient_id: 'p251022003', full_name: 'Omar Ali', phone: '+249123456791', address: 'Atbara City', age: 45, gender: 'male', type: 'emergency' }
//     ];

//     for (const patient of samplePatients) {
//       const existingPatient = await getOne('SELECT id FROM patients WHERE patient_id = ?', [patient.patient_id]);
//       if (!existingPatient) {
//         await runQuery(
//           `INSERT INTO patients (patient_id, full_name, phone, address, age, gender, type) VALUES (?, ?, ?, ?, ?, ?, ?)`,
//           [patient.patient_id, patient.full_name, patient.phone, patient.address, patient.age, patient.gender, patient.type]
//         );
//         console.log(`✅ Created patient: ${patient.full_name}`);
//       } else {
//         console.log(`✅ Patient already exists: ${patient.full_name}`);
//       }
//     }

//     console.log('🎉 Default data check completed successfully');

//     // Show summary
//     const deptCount = await getQuery('SELECT COUNT(*) as count FROM departments');
//     const userCount = await getQuery('SELECT COUNT(*) as count FROM users');
//     const doctorCount = await getQuery('SELECT COUNT(*) as count FROM doctors');
//     const nurseCount = await getQuery('SELECT COUNT(*) as count FROM nurses');
//     const patientCount = await getQuery('SELECT COUNT(*) as count FROM patients');

//     console.log('\n📊 Database Summary:');
//     console.log(`   Departments: ${deptCount[0].count}`);
//     console.log(`   Users: ${userCount[0].count}`);
//     console.log(`   Doctors: ${doctorCount[0].count}`);
//     console.log(`   Nurses: ${nurseCount[0].count}`);
//     console.log(`   Patients: ${patientCount[0].count}`);

//     console.log('\n🔑 Default Logins:');
//     console.log('   Admin: admin / admin123');
//     console.log('   Reception: reception / Reception123');
//     console.log('   Doctor: drjohn / Doctor123');
//     console.log('   Nurse: nurseemily / Nurse123');

//   } catch (error) {
//     console.error('❌ Error inserting default data:', error);
//     throw error;
//   }
// };

// // Helper function to create professional records (only for new users)
// async function createProfessionalRecords(user, userId) {
//   try {
//     switch (user.role) {
//       case 'doctor':
//         if (user.username.startsWith('dr')) {
//           await runQuery(
//             `INSERT INTO doctors (user_id, license_number, specialization, qualifications, years_of_experience, consultation_fee, max_daily_appointments) VALUES (?, ?, ?, ?, ?, ?, ?)`,
//             [userId, `LIC${userId}`, getSpecialization(user.full_name), 'MD, Board Certified', getRandomExperience(), getRandomFee(), getRandomMaxAppointments()]
//           );
//           console.log(`✅ Created doctor record: ${user.full_name}`);
//         } else if (user.username.startsWith('anest')) {
//           await runQuery(
//             `INSERT INTO anesthesiologists (user_id, license_number, specialization, qualifications, years_of_experience) VALUES (?, ?, ?, ?, ?)`,
//             [userId, `ALIC${userId}`, 'Anesthesiology', 'MD, Anesthesiology Board Certified', getRandomExperience()]
//           );
//           console.log(`✅ Created anesthesiologist record: ${user.full_name}`);
//         }
//         break;
//       case 'nurse':
//         if (user.username.startsWith('nurse')) {
//           await runQuery(
//             `INSERT INTO nurses (user_id, license_number, department, qualifications, years_of_experience) VALUES (?, ?, ?, ?, ?)`,
//             [userId, `RN${userId}`, getNurseDepartment(user.full_name), 'RN, BSN', getRandomExperience()]
//           );
//           console.log(`✅ Created nurse record: ${user.full_name}`);
//         } else if (user.username.startsWith('assist')) {
//           await runQuery(
//             `INSERT INTO medical_assistants (user_id, employee_id, department, qualifications, years_of_experience) VALUES (?, ?, ?, ?, ?)`,
//             [userId, `MA${userId}`, 'General', 'Certified Medical Assistant', getRandomExperience()]
//           );
//           console.log(`✅ Created medical assistant record: ${user.full_name}`);
//         }
//         break;
//       case 'labTech':
//         await runQuery(
//           `INSERT INTO technicians (user_id, employee_id, department, specialization, qualifications, years_of_experience) VALUES (?, ?, ?, ?, ?, ?)`,
//           [userId, `TECH${userId}`, 'Laboratory', 'Lab Equipment', 'Certified Laboratory Technician', getRandomExperience()]
//         );
//         console.log(`✅ Created technician record: ${user.full_name}`);
//         break;
//     }
//   } catch (error) {
//     console.error(`❌ Error creating professional record for ${user.username}:`, error);
//   }
// }

// // Helper function to update professional records
// async function updateProfessionalRecords(user, userId) {
//   try {
//     switch (user.role) {
//       case 'doctor':
//         if (user.username.startsWith('dr')) {
//           // Check if doctor record exists
//           const existingDoctor = await getOne('SELECT id FROM doctors WHERE user_id = ?', [userId]);
//           if (existingDoctor) {
//             await runQuery(
//               `UPDATE doctors SET license_number = ?, specialization = ?, qualifications = ?, years_of_experience = ?, consultation_fee = ?, max_daily_appointments = ? WHERE user_id = ?`,
//               [`LIC${userId}`, getSpecialization(user.full_name), 'MD, Board Certified', getRandomExperience(), getRandomFee(), getRandomMaxAppointments(), userId]
//             );
//           } else {
//             await runQuery(
//               `INSERT INTO doctors (user_id, license_number, specialization, qualifications, years_of_experience, consultation_fee, max_daily_appointments) VALUES (?, ?, ?, ?, ?, ?, ?)`,
//               [userId, `LIC${userId}`, getSpecialization(user.full_name), 'MD, Board Certified', getRandomExperience(), getRandomFee(), getRandomMaxAppointments()]
//             );
//           }
//           console.log(`✅ Updated doctor record: ${user.full_name}`);
//         } else if (user.username.startsWith('anest')) {
//           const existingAnesthesiologist = await getOne('SELECT id FROM anesthesiologists WHERE user_id = ?', [userId]);
//           if (existingAnesthesiologist) {
//             await runQuery(
//               `UPDATE anesthesiologists SET license_number = ?, specialization = ?, qualifications = ?, years_of_experience = ? WHERE user_id = ?`,
//               [`ALIC${userId}`, 'Anesthesiology', 'MD, Anesthesiology Board Certified', getRandomExperience(), userId]
//             );
//           } else {
//             await runQuery(
//               `INSERT INTO anesthesiologists (user_id, license_number, specialization, qualifications, years_of_experience) VALUES (?, ?, ?, ?, ?)`,
//               [userId, `ALIC${userId}`, 'Anesthesiology', 'MD, Anesthesiology Board Certified', getRandomExperience()]
//             );
//           }
//           console.log(`✅ Updated anesthesiologist record: ${user.full_name}`);
//         }
//         break;
//       case 'nurse':
//         if (user.username.startsWith('nurse')) {
//           const existingNurse = await getOne('SELECT id FROM nurses WHERE user_id = ?', [userId]);
//           if (existingNurse) {
//             await runQuery(
//               `UPDATE nurses SET license_number = ?, department = ?, qualifications = ?, years_of_experience = ? WHERE user_id = ?`,
//               [`RN${userId}`, getNurseDepartment(user.full_name), 'RN, BSN', getRandomExperience(), userId]
//             );
//           } else {
//             await runQuery(
//               `INSERT INTO nurses (user_id, license_number, department, qualifications, years_of_experience) VALUES (?, ?, ?, ?, ?)`,
//               [userId, `RN${userId}`, getNurseDepartment(user.full_name), 'RN, BSN', getRandomExperience()]
//             );
//           }
//           console.log(`✅ Updated nurse record: ${user.full_name}`);
//         } else if (user.username.startsWith('assist')) {
//           const existingAssistant = await getOne('SELECT id FROM medical_assistants WHERE user_id = ?', [userId]);
//           if (existingAssistant) {
//             await runQuery(
//               `UPDATE medical_assistants SET employee_id = ?, department = ?, qualifications = ?, years_of_experience = ? WHERE user_id = ?`,
//               [`MA${userId}`, 'General', 'Certified Medical Assistant', getRandomExperience(), userId]
//             );
//           } else {
//             await runQuery(
//               `INSERT INTO medical_assistants (user_id, employee_id, department, qualifications, years_of_experience) VALUES (?, ?, ?, ?, ?)`,
//               [userId, `MA${userId}`, 'General', 'Certified Medical Assistant', getRandomExperience()]
//             );
//           }
//           console.log(`✅ Updated medical assistant record: ${user.full_name}`);
//         }
//         break;
//       case 'labTech':
//         const existingTech = await getOne('SELECT id FROM technicians WHERE user_id = ?', [userId]);
//         if (existingTech) {
//           await runQuery(
//             `UPDATE technicians SET employee_id = ?, department = ?, specialization = ?, qualifications = ?, years_of_experience = ? WHERE user_id = ?`,
//             [`TECH${userId}`, 'Laboratory', 'Lab Equipment', 'Certified Laboratory Technician', getRandomExperience(), userId]
//           );
//         } else {
//           await runQuery(
//             `INSERT INTO technicians (user_id, employee_id, department, specialization, qualifications, years_of_experience) VALUES (?, ?, ?, ?, ?, ?)`,
//             [userId, `TECH${userId}`, 'Laboratory', 'Lab Equipment', 'Certified Laboratory Technician', getRandomExperience()]
//           );
//         }
//         console.log(`✅ Updated technician record: ${user.full_name}`);
//         break;
//     }
//   } catch (error) {
//     console.error(`❌ Error updating professional record for ${user.username}:`, error);
//   }
// }

// // Helper functions for generating dummy data
// function getSpecialization(name) {
//   const specializations = ['Cardiology', 'Neurology', 'Orthopedics', 'Pediatrics', 'Dermatology', 'Oncology'];
//   return specializations[Math.floor(Math.random() * specializations.length)];
// }

// function getNurseDepartment(name) {
//   const departments = ['Emergency', 'ICU', 'Pediatrics', 'Surgery', 'Cardiology', 'General'];
//   return departments[Math.floor(Math.random() * departments.length)];
// }

// function getRandomExperience() {
//   return Math.floor(Math.random() * 20) + 1;
// }

// function getRandomFee() {
//   return Math.floor(Math.random() * 200) + 50;
// }

// function getRandomMaxAppointments() {
//   const maxAppointments = [8, 10, 12, 15, 20];
//   return maxAppointments[Math.floor(Math.random() * maxAppointments.length)];
// }

// // Close database connection gracefully
// process.on('SIGINT', () => {
//   console.log('Closing database connection...');
//   db.close((err) => {
//     if (err) {
//       console.error('Error closing database:', err.message);
//     } else {
//       console.log('Database connection closed.');
//     }
//     process.exit(0);
//   });
// });

// module.exports = {
//   db,
//   runQuery,
//   getQuery,
//   getOne,
//   getDb,
//   beginTransaction,
//   commitTransaction,
//   rollbackTransaction,
//   initDatabase
// };

// config/database.js - UPDATED SCHEMA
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

// Enhanced helper functions with better error handling
const runQuery = (sql, params = []) => {
  return new Promise((resolve, reject) => {
    console.log('📝 Executing query:', sql);
    console.log('📝 With params:', params);
    
    db.run(sql, params, function (err) {
      if (err) {
        console.error('❌ Database run error:', err);
        console.error('❌ SQL:', sql);
        console.error('❌ Params:', params);
        reject(err);
      } else {
        console.log('✅ Database run successful - lastID:', this.lastID, 'changes:', this.changes);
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
    db.all(sql, params, (err, rows) => {
      if (err) {
        console.error('❌ Database getQuery error:', err);
        reject(err);
      } else {
        resolve(rows);
      }
    });
  });
};

const getOne = (sql, params = []) => {
  return new Promise((resolve, reject) => {
    db.get(sql, params, (err, row) => {
      if (err) {
        console.error('❌ Database getOne error:', err);
        reject(err);
      } else {
        resolve(row);
      }
    });
  });
};

// Enhanced transaction support
const beginTransaction = () => {
  return runQuery('BEGIN TRANSACTION');
};

const commitTransaction = () => {
  return runQuery('COMMIT');
};

const rollbackTransaction = () => {
  return runQuery('ROLLBACK');
};

// Database instance getter
const getDb = () => {
  return Promise.resolve(db);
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
        role TEXT CHECK(role IN ('admin', 'receptionist', 'manager', 'labTech', 'accountant', 'doctor', 'nurse')) NOT NULL,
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
        role TEXT CHECK(role IN ('admin', 'receptionist', 'manager', 'labTech', 'accountant', 'doctor', 'nurse')) NOT NULL,
        permissions TEXT NOT NULL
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
        blood_type TEXT,
        type TEXT CHECK(type IN ('inpatient', 'outpatient', 'emergency')) NOT NULL,
        symptoms TEXT,
        medical_history TEXT,
        insurance_details TEXT,
        emergency_contacts TEXT,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        CONSTRAINT unique_patient_id UNIQUE (patient_id)
      )
    `);
    await runQuery(`CREATE INDEX IF NOT EXISTS idx_patient_id ON patients(patient_id)`);
    console.log('✅ Patients table created');

    // Rooms table with pricing
    await runQuery(`
      CREATE TABLE IF NOT EXISTS rooms (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        room_number TEXT UNIQUE NOT NULL,
        room_type TEXT CHECK(room_type IN ('general', 'private', 'icu', 'emergency', 'operation')) NOT NULL,
        bed_count INTEGER NOT NULL,
        available_beds INTEGER NOT NULL,
        price_per_day REAL DEFAULT 0,
        features TEXT,
        is_available BOOLEAN DEFAULT 1,
        department_id INTEGER
      )
    `);
    console.log('✅ Rooms table created');

    // Admissions table for patient room assignments
    await runQuery(`
      CREATE TABLE IF NOT EXISTS admissions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_id INTEGER NOT NULL,
        room_id INTEGER NOT NULL,
        admission_date DATETIME NOT NULL,
        expected_discharge_date DATETIME,
        actual_discharge_date DATETIME,
        reason TEXT,
        status TEXT CHECK(status IN ('admitted', 'discharged', 'transferred')) DEFAULT 'admitted',
        notes TEXT,
        admitted_by_id INTEGER NOT NULL,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (patient_id) REFERENCES patients(id),
        FOREIGN KEY (room_id) REFERENCES rooms(id),
        FOREIGN KEY (admitted_by_id) REFERENCES users(id)
      )
    `);
    console.log('✅ Admissions table created');

// Add these new tables to your existing database.js

// Unified Medical Staff table
await runQuery(`
  CREATE TABLE IF NOT EXISTS medical_staff (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id INTEGER NOT NULL,
    staff_type TEXT CHECK(staff_type IN ('doctor', 'nurse', 'anesthesiologist', 'technician', 'medical_assistant')) NOT NULL,
    license_number TEXT,
    employee_id TEXT,
    specialization TEXT,
    department TEXT,
    qualifications TEXT,
    years_of_experience INTEGER DEFAULT 0,
    consultation_fee REAL DEFAULT 0,
    is_available BOOLEAN DEFAULT 1,
    available_days TEXT DEFAULT '["monday","tuesday","wednesday","thursday","friday"]',
    available_time_start TIME DEFAULT '09:00',
    available_time_end TIME DEFAULT '17:00',
    max_daily_appointments INTEGER DEFAULT 8,
    shift TEXT CHECK(shift IN ('morning', 'evening', 'night')) DEFAULT 'morning',
    rating REAL DEFAULT 0.0,
    total_appointments INTEGER DEFAULT 0,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
  )
`);
console.log('✅ Medical Staff table created');

// Updated Appointments table with payment status
await runQuery(`
  CREATE TABLE IF NOT EXISTS appointments (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    patient_id INTEGER NOT NULL,
    doctor_id INTEGER NOT NULL,
    appointment_date DATE NOT NULL,
    appointment_time TIME,
    type TEXT CHECK(type IN ('consultation', 'checkup', 'follow_up', 'emergency', 'surgery', 'lab_test', 'nurse_consultation')) DEFAULT 'consultation',
    reason TEXT NOT NULL,
    is_emergency BOOLEAN DEFAULT 0,
    notes TEXT,
    status TEXT CHECK(status IN ('pending_payment', 'confirmed', 'scheduled', 'completed', 'cancelled', 'no_show', 'refunded')) DEFAULT 'pending_payment',
    created_by_id INTEGER NOT NULL,
    billing_id INTEGER,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME,
    FOREIGN KEY (patient_id) REFERENCES patients(id),
    FOREIGN KEY (doctor_id) REFERENCES medical_staff(id),
    FOREIGN KEY (created_by_id) REFERENCES users(id),
    FOREIGN KEY (billing_id) REFERENCES billing(id)
  )
`);
console.log('✅ Appointments table updated');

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
    FOREIGN KEY (patient_id) REFERENCES patients(id)
  )
`);
console.log('✅ Patient History table created');

// Update existing tables to use medical_staff
await runQuery(`DROP TABLE IF EXISTS doctors`);
await runQuery(`DROP TABLE IF EXISTS nurses`);
await runQuery(`DROP TABLE IF EXISTS anesthesiologists`);
await runQuery(`DROP TABLE IF EXISTS technicians`);
await runQuery(`DROP TABLE IF EXISTS medical_assistants`);
    // NEW: Appointment billing table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS appointment_billing (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        appointment_id INTEGER NOT NULL,
        patient_id INTEGER NOT NULL,
        bill_number TEXT UNIQUE NOT NULL,
        total_amount REAL NOT NULL,
        discount_amount REAL DEFAULT 0,
        tax_amount REAL DEFAULT 0,
        final_amount REAL NOT NULL,
        paid_amount REAL DEFAULT 0,
        balance_amount REAL GENERATED ALWAYS AS (final_amount - paid_amount) VIRTUAL,
        payment_status TEXT CHECK(payment_status IN ('pending', 'partial', 'paid', 'refunded')) DEFAULT 'pending',
        payment_date DATETIME,
        payment_method TEXT CHECK(payment_method IN ('cash', 'card', 'insurance', 'online')) DEFAULT 'cash',
        payment_reference TEXT,
        processed_by_id INTEGER,
        notes TEXT,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (appointment_id) REFERENCES appointments(id),
        FOREIGN KEY (patient_id) REFERENCES patients(id),
        FOREIGN KEY (processed_by_id) REFERENCES users(id)
      )
    `);
    console.log('✅ Appointment billing table created');

    // Operations table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS operations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_id INTEGER NOT NULL,
        operation_name TEXT NOT NULL,
        description TEXT,
        surgeon_id INTEGER NOT NULL,
        assistant_doctor_id INTEGER,
        room_id INTEGER NOT NULL,
        scheduled_date DATETIME NOT NULL,
        estimated_duration INTEGER,
        actual_duration INTEGER,
        status TEXT CHECK(status IN ('scheduled', 'in_progress', 'completed', 'cancelled')) DEFAULT 'scheduled',
        pre_op_notes TEXT,
        post_op_notes TEXT,
        complications TEXT,
        created_by_id INTEGER NOT NULL,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME,
        FOREIGN KEY (patient_id) REFERENCES patients(id),
        FOREIGN KEY (surgeon_id) REFERENCES medical_staff(id),
        FOREIGN KEY (assistant_doctor_id) REFERENCES medical_staff(id),
        FOREIGN KEY (room_id) REFERENCES rooms(id),
        FOREIGN KEY (created_by_id) REFERENCES users(id)
      )
    `);
    console.log('✅ Operations table created');

    // Lab test types table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS lab_test_types (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        description TEXT,
        price REAL NOT NULL,
        normal_range TEXT,
        turnaround_time INTEGER,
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
        sample_collected_date DATETIME,
        result TEXT,
        normal_range TEXT,
        units TEXT,
        status TEXT CHECK(status IN ('requested', 'sample_collected', 'in_progress', 'completed', 'cancelled')) DEFAULT 'requested',
        notes TEXT,
        priority TEXT CHECK(priority IN ('routine', 'urgent', 'stat')) DEFAULT 'routine',
        FOREIGN KEY (patient_id) REFERENCES patients(id),
        FOREIGN KEY (test_type_id) REFERENCES lab_test_types(id),
        FOREIGN KEY (requested_by_id) REFERENCES users(id),
        FOREIGN KEY (performed_by_id) REFERENCES users(id)
      )
    `);
    console.log('✅ Lab tests table created');

    // Service types table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS service_types (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category TEXT CHECK(category IN ('consultation', 'procedure', 'test', 'room', 'medication', 'other')) NOT NULL,
        description TEXT,
        default_price REAL NOT NULL,
        is_active BOOLEAN DEFAULT 1
      )
    `);
    console.log('✅ Service types table created');

    // Billing table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS billing (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_id INTEGER NOT NULL,
        bill_number TEXT UNIQUE NOT NULL,
        bill_date DATETIME DEFAULT CURRENT_TIMESTAMP,
        due_date DATETIME,
        total_amount REAL NOT NULL,
        discount_amount REAL DEFAULT 0,
        tax_amount REAL DEFAULT 0,
        final_amount REAL NOT NULL,
        paid_amount REAL DEFAULT 0,
        balance_amount REAL GENERATED ALWAYS AS (final_amount - paid_amount) VIRTUAL,
        payment_status TEXT CHECK(payment_status IN ('pending', 'partial', 'paid', 'overdue')) DEFAULT 'pending',
        payment_date DATETIME,
        payment_method TEXT CHECK(payment_method IN ('cash', 'card', 'insurance', 'online')) DEFAULT 'cash',
        payment_reference TEXT,
        insurance_claim_number TEXT,
        created_by_id INTEGER NOT NULL,
        notes TEXT,
        FOREIGN KEY (patient_id) REFERENCES patients(id),
        FOREIGN KEY (created_by_id) REFERENCES users(id)
      )
    `);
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
        quantity REAL NOT NULL DEFAULT 1,
        unit_price REAL NOT NULL,
        total_price REAL NOT NULL,
        FOREIGN KEY (billing_id) REFERENCES billing(id) ON DELETE CASCADE
      )
    `);
    console.log('✅ Billing items table created');

    // Payments table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS payments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        billing_id INTEGER NOT NULL,
        patient_id INTEGER NOT NULL,
        amount REAL NOT NULL,
        payment_date DATETIME DEFAULT CURRENT_TIMESTAMP,
        payment_method TEXT CHECK(payment_method IN ('cash', 'card', 'insurance', 'online')) NOT NULL,
        reference_number TEXT,
        received_by_id INTEGER NOT NULL,
        notes TEXT,
        FOREIGN KEY (billing_id) REFERENCES billing(id),
        FOREIGN KEY (patient_id) REFERENCES patients(id),
        FOREIGN KEY (received_by_id) REFERENCES users(id)
      )
    `);
    console.log('✅ Payments table created');

    // Receipts table
    await runQuery(`
      CREATE TABLE IF NOT EXISTS receipts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        receipt_number TEXT UNIQUE NOT NULL,
        payment_id INTEGER NOT NULL,
        patient_id INTEGER NOT NULL,
        amount REAL NOT NULL,
        issued_date DATETIME DEFAULT CURRENT_TIMESTAMP,
        issued_by_id INTEGER NOT NULL,
        notes TEXT,
        FOREIGN KEY (payment_id) REFERENCES payments(id),
        FOREIGN KEY (patient_id) REFERENCES patients(id),
        FOREIGN KEY (issued_by_id) REFERENCES users(id)
      )
    `);
    console.log('✅ Receipts table created');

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

// Insert comprehensive default data
const insertDefaultData = async () => {
  try {
    console.log('📝 Checking and inserting default data...');

    // Insert default departments (only if they don't exist)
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
      ['Administration', 'Hospital administration and management']
    ];

    for (const [name, description] of departments) {
      const existingDept = await getOne('SELECT id FROM departments WHERE name = ?', [name]);
      if (!existingDept) {
        await runQuery(
          'INSERT INTO departments (name, description) VALUES (?, ?)',
          [name, description]
        );
        console.log(`✅ Created department: ${name}`);
      } else {
        console.log(`✅ Department already exists: ${name}`);
      }
    }

    // Define comprehensive default users with hashed passwords
    console.log('👤 Checking default users...');
    const users = [
      // Administrative staff
      { username: 'admin', password: 'admin123', full_name: 'System Administrator', role: 'admin', email: 'admin@hospital.com', phone: '+1234567890' },
      { username: 'reception', password: 'Reception123', full_name: 'Receptionist User', role: 'receptionist', email: 'reception@hospital.com', phone: '+1234567891' },
      { username: 'manager', password: 'Manager123', full_name: 'System Manager', role: 'manager', email: 'manager@hospital.com', phone: '+1234567892' },
      { username: 'labtech', password: 'Labtech123', full_name: 'Lab Technician', role: 'labTech', email: 'labtech@hospital.com', phone: '+1234567893' },
      { username: 'accountant', password: 'Accountant123', full_name: 'Accountant', role: 'accountant', email: 'accountant@hospital.com', phone: '+1234567894' },
      
      // Medical doctors
      { username: 'drjohn', password: 'Doctor123', full_name: 'Dr. John Smith', role: 'doctor', email: 'drjohn@hospital.com', phone: '+1234567895' },
      { username: 'drsarah', password: 'Doctor123', full_name: 'Dr. Sarah Johnson', role: 'doctor', email: 'drsarah@hospital.com', phone: '+1234567896' },
      { username: 'drmichael', password: 'Doctor123', full_name: 'Dr. Michael Chen', role: 'doctor', email: 'drmichael@hospital.com', phone: '+1234567897' },
      
      // Nursing staff
      { username: 'nurseemily', password: 'Nurse123', full_name: 'Emily Davis', role: 'nurse', email: 'emily@hospital.com', phone: '+1234567898' },
      { username: 'nurserobert', password: 'Nurse123', full_name: 'Robert Wilson', role: 'nurse', email: 'robert@hospital.com', phone: '+1234567899' },
      
      // Specialized medical staff
      { username: 'anestdavid', password: 'Doctor123', full_name: 'Dr. David Brown', role: 'doctor', email: 'david@hospital.com', phone: '+1234567800' },
      { username: 'techjames', password: 'Tech123', full_name: 'James Miller', role: 'labTech', email: 'james@hospital.com', phone: '+1234567801' },
      { username: 'assistlisa', password: 'Assistant123', full_name: 'Lisa Garcia', role: 'nurse', email: 'lisa@hospital.com', phone: '+1234567802' }
    ];

    for (const user of users) {
      const existingUser = await getOne('SELECT id FROM users WHERE username = ?', [user.username]);
      
      if (!existingUser) {
        const hashedPassword = await hashPassword(user.password);
        const result = await runQuery(
          `INSERT INTO users (username, password, full_name, role, email, phone, is_active) 
           VALUES (?, ?, ?, ?, ?, ?, 1)`,
          [user.username, hashedPassword, user.full_name, user.role, user.email, user.phone]
        );
        
        console.log(`✅ Created user: ${user.username} with ID: ${result.lastID}`);
        
        // Create professional records in unified medical_staff table
        await createMedicalStaffRecords(user, result.lastID);
      } else {
        console.log(`✅ User already exists: ${user.username}`);
      }
    }

    // Insert role permissions (only if they don't exist)
    console.log('🔐 Checking role permissions...');
    const permissions = {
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
        settings: { view: true, create: true, edit: true, delete: true }
      },
      receptionist: {
        dashboard: { view: true, create: false, edit: false, delete: false },
        patients: { view: true, create: true, edit: true, delete: false },
        appointments: { view: true, create: true, edit: true, delete: false }, // Can't delete appointments
        rooms: { view: true, create: false, edit: false, delete: false },
        operations: { view: false, create: false, edit: false, delete: false },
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
        rooms: { view: true, create: true, edit: true, delete: true },
        operations: { view: true, create: true, edit: true, delete: true },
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
        rooms: { view: false, create: false, edit: false, delete: false },
        operations: { view: false, create: false, edit: false, delete: false },
        laboratory: { view: true, create: true, edit: true, delete: false },
        billing: { view: false, create: false, edit: false, delete: false },
        hr: { view: false, create: false, edit: false, delete: false },
        reports: { view: true, create: true, edit: true, delete: false },
        settings: { view: false, create: false, edit: false, delete: false }
      },
      accountant: {
        dashboard: { view: true, create: false, edit: false, delete: false },
        patients: { view: true, create: false, edit: false, delete: false },
        appointments: { view: true, create: false, edit: true, delete: false }, // Can edit payment status
        rooms: { view: false, create: false, edit: false, delete: false },
        operations: { view: false, create: false, edit: false, delete: false },
        laboratory: { view: false, create: false, edit: false, delete: false },
        billing: { view: true, create: true, edit: true, delete: true },
        hr: { view: true, create: false, edit: false, delete: false },
        reports: { view: true, create: true, edit: true, delete: false },
        settings: { view: false, create: false, edit: false, delete: false }
      },
      doctor: {
        dashboard: { view: true, create: false, edit: false, delete: false },
        patients: { view: true, create: true, edit: true, delete: false },
        appointments: { view: true, create: true, edit: true, delete: false }, // Can't delete appointments
        rooms: { view: true, create: false, edit: false, delete: false },
        operations: { view: true, create: true, edit: true, delete: false },
        laboratory: { view: true, create: true, edit: true, delete: false },
        billing: { view: false, create: false, edit: false, delete: false },
        hr: { view: false, create: false, edit: false, delete: false },
        reports: { view: true, create: false, edit: false, delete: false },
        settings: { view: false, create: false, edit: false, delete: false }
      },
      nurse: {
        dashboard: { view: true, create: false, edit: false, delete: false },
        patients: { view: true, create: true, edit: true, delete: false },
        appointments: { view: true, create: false, edit: false, delete: false },
        rooms: { view: true, create: false, edit: false, delete: false },
        operations: { view: true, create: false, edit: false, delete: false },
        laboratory: { view: false, create: false, edit: false, delete: false },
        billing: { view: false, create: false, edit: false, delete: false },
        hr: { view: false, create: false, edit: false, delete: false },
        reports: { view: true, create: false, edit: false, delete: false },
        settings: { view: false, create: false, edit: false, delete: false }
      }
    };

    for (const [role, permissionData] of Object.entries(permissions)) {
      const existingPermission = await getOne('SELECT id FROM role_permissions WHERE role = ?', [role]);
      if (!existingPermission) {
        await runQuery(
          'INSERT INTO role_permissions (role, permissions) VALUES (?, ?)',
          [role, JSON.stringify(permissionData)]
        );
        console.log(`✅ Created permissions for: ${role}`);
      } else {
        console.log(`✅ Permissions already exist for: ${role}`);
      }
    }

    // Insert default system settings (only if they don't exist)
    console.log('⚙️ Checking system settings...');
    const existingSettings = await getOne('SELECT id FROM system_settings');
    if (!existingSettings) {
      const systemSettings = {
        hospitalName: 'All Care Hospital',
        hospitalAddress: 'Main Market, Atbara City, River Nile State',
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
        `INSERT INTO system_settings 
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
    } else {
      console.log('✅ System settings already exist');
    }

    // Create some sample patients for testing (only if they don't exist)
    console.log('👥 Checking sample patients...');
    const samplePatients = [
      { patient_id: 'p251022001', full_name: 'Ahmed Mohammed', phone: '+249123456789', address: 'Atbara City', age: 35, gender: 'male', type: 'outpatient' },
      { patient_id: 'p251022002', full_name: 'Fatima Hassan', phone: '+249123456790', address: 'Atbara City', age: 28, gender: 'female', type: 'inpatient' },
      { patient_id: 'p251022003', full_name: 'Omar Ali', phone: '+249123456791', address: 'Atbara City', age: 45, gender: 'male', type: 'emergency' }
    ];

    for (const patient of samplePatients) {
      const existingPatient = await getOne('SELECT id FROM patients WHERE patient_id = ?', [patient.patient_id]);
      if (!existingPatient) {
        await runQuery(
          `INSERT INTO patients (patient_id, full_name, phone, address, age, gender, type) VALUES (?, ?, ?, ?, ?, ?, ?)`,
          [patient.patient_id, patient.full_name, patient.phone, patient.address, patient.age, patient.gender, patient.type]
        );
        console.log(`✅ Created patient: ${patient.full_name}`);
      } else {
        console.log(`✅ Patient already exists: ${patient.full_name}`);
      }
    }

    console.log('🎉 Default data check completed successfully');

    // Show summary
    const deptCount = await getQuery('SELECT COUNT(*) as count FROM departments');
    const userCount = await getQuery('SELECT COUNT(*) as count FROM users');
    const medicalStaffCount = await getQuery('SELECT COUNT(*) as count FROM medical_staff');
    const patientCount = await getQuery('SELECT COUNT(*) as count FROM patients');

    console.log('\n📊 Database Summary:');
    console.log(`   Departments: ${deptCount[0].count}`);
    console.log(`   Users: ${userCount[0].count}`);
    console.log(`   Medical Staff: ${medicalStaffCount[0].count}`);
    console.log(`   Patients: ${patientCount[0].count}`);

    console.log('\n🔑 Default Logins:');
    console.log('   Admin: admin / admin123');
    console.log('   Reception: reception / Reception123');
    console.log('   Doctor: drjohn / Doctor123');
    console.log('   Nurse: nurseemily / Nurse123');

  } catch (error) {
    console.error('❌ Error inserting default data:', error);
    throw error;
  }
};

// NEW: Helper function to create medical staff records in unified table
async function createMedicalStaffRecords(user, userId) {
  try {
    let staffData = {
      user_id: userId,
      is_available: true
    };

    switch (user.role) {
      case 'doctor':
        if (user.username.startsWith('dr')) {
          staffData.staff_type = 'doctor';
          staffData.license_number = `LIC${userId}`;
          staffData.specialization = getSpecialization(user.full_name);
          staffData.qualifications = 'MD, Board Certified';
          staffData.years_of_experience = getRandomExperience();
          staffData.consultation_fee = getRandomFee();
          staffData.max_daily_appointments = getRandomMaxAppointments();
        } else if (user.username.startsWith('anest')) {
          staffData.staff_type = 'anesthesiologist';
          staffData.license_number = `ALIC${userId}`;
          staffData.specialization = 'Anesthesiology';
          staffData.qualifications = 'MD, Anesthesiology Board Certified';
          staffData.years_of_experience = getRandomExperience();
        }
        break;
      case 'nurse':
        if (user.username.startsWith('nurse')) {
          staffData.staff_type = 'nurse';
          staffData.license_number = `RN${userId}`;
          staffData.department = getNurseDepartment(user.full_name);
          staffData.qualifications = 'RN, BSN';
          staffData.years_of_experience = getRandomExperience();
          staffData.shift = 'morning';
        } else if (user.username.startsWith('assist')) {
          staffData.staff_type = 'medical_assistant';
          staffData.employee_id = `MA${userId}`;
          staffData.department = 'General';
          staffData.qualifications = 'Certified Medical Assistant';
          staffData.years_of_experience = getRandomExperience();
        }
        break;
      case 'labTech':
        staffData.staff_type = 'technician';
        staffData.employee_id = `TECH${userId}`;
        staffData.department = 'Laboratory';
        staffData.specialization = 'Lab Equipment';
        staffData.qualifications = 'Certified Laboratory Technician';
        staffData.years_of_experience = getRandomExperience();
        break;
    }

    // Only insert if we have staff_type defined
    if (staffData.staff_type) {
      const columns = Object.keys(staffData);
      const values = Object.values(staffData);
      const placeholders = columns.map(() => '?').join(', ');
      
      await runQuery(
        `INSERT INTO medical_staff (${columns.join(', ')}) VALUES (${placeholders})`,
        values
      );
      console.log(`✅ Created ${staffData.staff_type} record: ${user.full_name}`);
    }
  } catch (error) {
    console.error(`❌ Error creating medical staff record for ${user.username}:`, error);
  }
}

// Helper functions for generating dummy data
function getSpecialization(name) {
  const specializations = ['Cardiology', 'Neurology', 'Orthopedics', 'Pediatrics', 'Dermatology', 'Oncology'];
  return specializations[Math.floor(Math.random() * specializations.length)];
}

function getNurseDepartment(name) {
  const departments = ['Emergency', 'ICU', 'Pediatrics', 'Surgery', 'Cardiology', 'General'];
  return departments[Math.floor(Math.random() * departments.length)];
}

function getRandomExperience() {
  return Math.floor(Math.random() * 20) + 1;
}

function getRandomFee() {
  return Math.floor(Math.random() * 200) + 50;
}

function getRandomMaxAppointments() {
  const maxAppointments = [8, 10, 12, 15, 20];
  return maxAppointments[Math.floor(Math.random() * maxAppointments.length)];
}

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
  initDatabase
};