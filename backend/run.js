// run.js - FIXED
const { execSync } = require('child_process');
const fs = require('fs');
const path = require('path');
const os = require('os');

console.log('🏥 Hospital Management System - Starting...\n');

// Platform detection
const isWindows = os.platform() === 'win32';
const isMac = os.platform() === 'darwin';

// Colors for console output
const colors = {
    reset: '\x1b[0m',
    bright: '\x1b[1m',
    red: '\x1b[31m',
    green: '\x1b[32m',
    yellow: '\x1b[33m',
    blue: '\x1b[34m',
    magenta: '\x1b[35m',
    cyan: '\x1b[36m'
};

function logSuccess(message) {
    console.log(`${colors.green}✅${colors.reset} ${message}`);
}

function logWarning(message) {
    console.log(`${colors.yellow}⚠️${colors.reset} ${message}`);
}

function logError(message) {
    console.log(`${colors.red}❌${colors.reset} ${message}`);
}

function logInfo(message) {
    console.log(`${colors.blue}ℹ️${colors.reset} ${message}`);
}

try {
    // Check if we're in the right directory
    if (!fs.existsSync('package.json')) {
        logError('Please run this script from the backend directory');
        process.exit(1);
    }

    logInfo('Installing/updating dependencies...');
    execSync('npm install', { stdio: 'inherit' });

    // Check if database already exists to avoid re-initialization
    const dbPath = path.join(__dirname, 'hospital_management.db');
    const dbExists = fs.existsSync(dbPath);
    
    if (dbExists) {
        logWarning('Database already exists, skipping initialization');
        logInfo('To reset database, delete hospital_management.db file');
    } else {
        logInfo('Database will be initialized when server starts...');
    }

    // Check if Flutter directory exists and build if needed
    const flutterPath = path.join('..', 'hospital_management_client');
    const flutterBuildPath = path.join(flutterPath, 'build', 'web');
    
    if (!fs.existsSync(flutterPath)) {
        logWarning('Flutter project not found, starting server in API-only mode');
        logInfo('Frontend will not be available until Flutter project is built');
    } else {
        logInfo('Building Flutter web app...');
        try {
            // Check if Flutter is available
            execSync('flutter --version', { stdio: 'pipe' });
            
            execSync('flutter clean', { cwd: flutterPath, stdio: 'inherit' });
            execSync('flutter pub get', { cwd: flutterPath, stdio: 'inherit' });
            execSync('flutter build web --release', { cwd: flutterPath, stdio: 'inherit' });
            logSuccess('Flutter web app built successfully');
        } catch (flutterError) {
            logWarning('Flutter build failed, starting server in API-only mode');
            logInfo('You can build Flutter later and restart the server');
        }
    }

    console.log(`\n${colors.bright}${colors.green}🎉 System ready! Starting server...${colors.reset}`);
    console.log(`${colors.cyan}📍 Access at: http://localhost:5001${colors.reset}`);
    
    console.log(`\n${colors.bright}🔑 Default Logins:${colors.reset}`);
    console.log('   Admin:      admin / admin123');
    console.log('   Reception:  reception / Reception123');
    console.log('   Accountant: accountant / Accountant123');
    console.log('   Lab Tech:   labTech / Labtech123');
    
    console.log(`\n${colors.yellow}⚡ Server running... Press Ctrl+C to stop${colors.reset}\n`);

    // Start the server
    execSync('node app.js', { stdio: 'inherit' });

} catch (error) {
    logError(`Startup failed: ${error.message}`);
    
    // Provide helpful suggestions based on common errors
    if (error.message.includes('flutter')) {
        console.log(`\n${colors.yellow}💡 Flutter Tips:${colors.reset}`);
        console.log('   - Make sure Flutter is installed and in your PATH');
        console.log('   - Run: flutter doctor to check Flutter installation');
        console.log('   - You can run without Flutter: node app.js');
    }
    
    if (error.message.includes('npm')) {
        console.log(`\n${colors.yellow}💡 NPM Tips:${colors.reset}`);
        console.log('   - Make sure Node.js is installed (node --version)');
        console.log('   - Try: npm cache clean --force');
        console.log('   - Try deleting node_modules and package-lock.json, then run npm install again');
    }
    
    process.exit(1);
}