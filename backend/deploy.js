// const { execSync } = require('child_process');
// const fs = require('fs');
// const path = require('path');

// console.log('🚀 Starting Hospital Management System Deployment...\n');

// try {
//     // Step 1: Build Flutter Web
//     console.log('📱 Building Flutter Web...');
//     const flutterProjectPath = path.join(__dirname, '../hospital_management_client');

//     if (!fs.existsSync(flutterProjectPath)) {
//         console.error('❌ Flutter project not found at:', flutterProjectPath);
//         process.exit(1);
//     }

//     execSync('flutter build web --release', {
//         cwd: flutterProjectPath,
//         stdio: 'inherit'
//     });
//     console.log('✅ Flutter Web build completed\n');

//     // Step 2: Check build files
//     console.log('🔍 Verifying build files...');
//     const buildPath = path.join(flutterProjectPath, 'build/web');
//     const essentialFiles = ['index.html', 'main.dart.js', 'flutter.js'];

//     essentialFiles.forEach(file => {
//         const filePath = path.join(buildPath, file);
//         if (!fs.existsSync(filePath)) {
//             console.error(`❌ Missing essential file: ${file}`);
//             process.exit(1);
//         }
//     });
//     console.log('✅ All essential files present\n');

//     // Step 3: Start server
//     console.log('🚀 Starting Node.js server...');
//     console.log('\n🎉 Deployment completed!');
//     console.log('\n📱 Access your application at:');
//     console.log('   http://localhost:5000');
//     console.log('\n🔑 Default login:');
//     console.log('   Username: admin');
//     console.log('   Password: admin123');

// } catch (error) {
//     console.error('❌ Deployment failed:', error.message);
//     process.exit(1);
// }