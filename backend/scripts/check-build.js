const fs = require('fs');
const path = require('path');

const buildPath = path.join(__dirname, '../hospital_management_client/build/web');

function checkDirectory(dir, depth = 0) {
    const indent = '  '.repeat(depth);

    try {
        const items = fs.readdirSync(dir);

        console.log(`${indent}📁 ${path.basename(dir)}/`);

        for (const item of items) {
            const itemPath = path.join(dir, item);
            const stat = fs.statSync(itemPath);

            if (stat.isDirectory()) {
                checkDirectory(itemPath, depth + 1);
            } else {
                console.log(`${indent}  📄 ${item} (${stat.size} bytes)`);
            }
        }
    } catch (error) {
        console.log(`${indent}❌ Cannot access directory: ${error.message}`);
    }
}

console.log('🔍 Checking Flutter Web build structure...\n');
checkDirectory(buildPath);

// Check for essential files
const essentialFiles = [
    'index.html',
    'main.dart.js',
    'flutter.js',
    'assets/AssetManifest.json',
    'assets/FontManifest.json'
];

console.log('\n🔍 Checking essential files...');
essentialFiles.forEach(file => {
    const filePath = path.join(buildPath, file);
    const exists = fs.existsSync(filePath);
    console.log(`${exists ? '✅' : '❌'} ${file}`);
});

console.log('\n📊 Build check completed!');