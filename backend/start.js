const { execSync, spawn } = require('child_process');
const fs = require('fs');
const path = require('path');
const os = require('os');

class SystemStarter {
  constructor() {
    this.platform = os.platform();
    this.isWindows = this.platform === 'win32';
    this.isMac = this.platform === 'darwin';
    this.isLinux = this.platform === 'linux';

    console.log(`🚀 Starting Hospital Management System on ${this.getPlatformName()}...\n`);
  }

  getPlatformName() {
    if (this.isWindows) return 'Windows';
    if (this.isMac) return 'macOS';
    if (this.isLinux) return 'Linux';
    return 'Unknown';
  }async initializePermissions() {
  console.log('\n🔐 Initializing role permissions...');
  
  try {
    this.runCommand('node scripts/init-permissions.js');
    console.log('✅ Permissions initialized successfully');
    return true;
  } catch (error) {
    console.log('❌ Permission initialization failed');
    return false;
  }
}

  runCommand(command, options = {}) {
    try {
      if (options.async) {
        return spawn(command, {
          shell: true,
          stdio: 'inherit',
          ...options
        });
      } else {
        return execSync(command, {
          stdio: 'inherit',
          ...options
        });
      }
    } catch (error) {
      console.error(`❌ Command failed: ${command}`);
      console.error(error.message);
      return null;
    }
  }

  async checkPrerequisites() {
    console.log('🔍 Checking prerequisites...');

    // Check Node.js
    try {
      const nodeVersion = execSync('node --version', { encoding: 'utf8' }).trim();
      console.log(`✅ Node.js: ${nodeVersion}`);
    } catch (error) {
      console.log('❌ Node.js is not installed. Please install Node.js from https://nodejs.org');
      return false;
    }

    // Check npm
    try {
      const npmVersion = execSync('npm --version', { encoding: 'utf8' }).trim();
      console.log(`✅ npm: ${npmVersion}`);
    } catch (error) {
      console.log('❌ npm is not available');
      return false;
    }

    // Check Flutter
    try {
      const flutterVersion = execSync('flutter --version', { encoding: 'utf8' }).split('\n')[0];
      console.log(`✅ Flutter: ${flutterVersion}`);
    } catch (error) {
      console.log('❌ Flutter is not installed or not in PATH');
      console.log('   Please install Flutter from https://flutter.dev');
      return false;
    }

    return true;
  }

  async buildFlutterWeb() {
    console.log('\n📱 Building Flutter Web Application...');

    const flutterPath = path.join(__dirname, '../hospital_management_client');

    if (!fs.existsSync(flutterPath)) {
      console.log('❌ Flutter project not found. Please ensure the project structure is correct.');
      return false;
    }

    try {
      // Clean previous build
      console.log('🧹 Cleaning previous build...');
      this.runCommand('flutter clean', { cwd: flutterPath });

      // Get dependencies
      console.log('📦 Getting Flutter dependencies...');
      this.runCommand('flutter pub get', { cwd: flutterPath });

      // Build for web
      console.log('🏗️ Building for web (this may take a few minutes)...');
      this.runCommand('flutter build web --release --pwa-strategy none', { cwd: flutterPath });

      console.log('✅ Flutter Web build completed successfully');
      return true;
    } catch (error) {
      console.log('❌ Flutter build failed');
      return false;
    }
  }

  // async setupBackend() {
  //   console.log('\n⚙️ Setting up Backend Server...');

  //   try {
  //     // Install dependencies
  //     console.log('📦 Installing backend dependencies...');
  //     this.runCommand('npm install');

  //     // Initialize database
  //     console.log('🗄️ Initializing database...');
  //     this.runCommand('npm run init-db');
  //     // initialize permissions 
  //     console.log('🔐 Initializing role permissions...');
  //     execSync('node scripts/init-permissions.js', { stdio: 'inherit' });
  //     console.log('✅ Backend setup completed');
  //     return true;
  //   } catch (error) {
  //     console.log('❌ Backend setup failed');
  //     return false;
  //   }
  // }
async setupBackend() {
  console.log('\n⚙️ Setting up Backend Server...');

  try {
    // Install dependencies
    console.log('📦 Installing backend dependencies...');
    this.runCommand('npm install');

    // Initialize database
    console.log('🗄️ Initializing database...');
    this.runCommand('npm run init-db');

    // Initialize permissions
    if (!await this.initializePermissions()) {
      return false;
    }

    console.log('✅ Backend setup completed');
    return true;
  } catch (error) {
    console.log('❌ Backend setup failed');
    return false;
  }
}

  getNetworkIPs() {
    const interfaces = os.networkInterfaces();
    const ips = [];

    for (const interfaceName in interfaces) {
      for (const interface of interfaces[interfaceName]) {
        if (interface.family === 'IPv4' && !interface.internal) {
          ips.push(interface.address);
        }
      }
    }

    return ips;
  }

  displayAccessInfo() {
    const ips = this.getNetworkIPs();

    console.log('\n🎉 Hospital Management System is ready!');
    console.log('\n📱 Access URLs:');
    console.log(`   Local: http://localhost:5000`);

    if (ips.length > 0) {
      console.log('\n🌐 Network Access:');
      ips.forEach(ip => {
        console.log(`   http://${ip}:5000`);
      });
    }

    console.log('\n🔑 Default Login Credentials:');
    console.log('   Username: admin');
    console.log('   Password: admin123');

    console.log('\n⚡ Server is running... Press Ctrl+C to stop');
  }

  async start() {
    // Check prerequisites
    if (!await this.checkPrerequisites()) {
      process.exit(1);
    }

    // Setup backend
    if (!await this.setupBackend()) {
      process.exit(1);
    }

    // Build Flutter web
    if (!await this.buildFlutterWeb()) {
      process.exit(1);
    }

    // Display access information
    this.displayAccessInfo();

    // Start the server
    console.log('\n🚀 Starting Node.js server...\n');
    this.runCommand('node app.js', { async: true });
  }
}

// Start the system
new SystemStarter().start();