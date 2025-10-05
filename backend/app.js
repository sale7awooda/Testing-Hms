const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const rateLimit = require('express-rate-limit');
const path = require('path');
const { initDatabase } = require('./config/database');

// Import routes
const authRoutes = require('./routes/auth');
const patientRoutes = require('./routes/patients');
const appointmentRoutes = require('./routes/appointments');
const laboratoryRoutes = require('./routes/laboratory');
const billingRoutes = require('./routes/billing');
const hrRoutes = require('./routes/hr');
const reportsRoutes = require('./routes/reports');
const settingsRoutes = require('./routes/settings');

const app = express();
// const PORT = process.env.PORT || 5000;
const PORT = process.env.PORT || 5001; // Change to 5001 or any available port

// Get local network IPs dynamically
const os = require('os');
const interfaces = os.networkInterfaces();

// Define allowed origins - UPDATED FOR FLUTTER WEB DEVELOPMENT
const allowedOrigins = [
    // Flutter Web development servers (common ports)
    'http://localhost:3000',
    'http://localhost:5000',
    'http://localhost:8080',
    'http://localhost:8081',
    'http://localhost:8000',
    'http://localhost:9000',
    'http://127.0.0.1:3000',
    'http://127.0.0.1:5000',
    'http://127.0.0.1:8080',
    'http://127.0.0.1:8081',
    'http://127.0.0.1:8000',
    'http://127.0.0.1:9000',

    // Flutter Web random development ports (pattern)
    /http:\/\/localhost:\d+/,
    /http:\/\/127.0.0.1:\d+/,
];

// Add dynamic local IPs
for (const interfaceName in interfaces) {
    for (const interface of interfaces[interfaceName]) {
        if (interface.family === 'IPv4' && !interface.internal) {
            allowedOrigins.push(`http://${interface.address}:3000`);
            allowedOrigins.push(`http://${interface.address}:5000`);
            allowedOrigins.push(`http://${interface.address}:8080`);
            allowedOrigins.push(`http://${interface.address}:8081`);
            // Add pattern for dynamic ports on network IPs
            allowedOrigins.push(new RegExp(`http://${interface.address}:\\d+`));
        }
    }
}

console.log('Allowed CORS origins:', allowedOrigins);

// Security middleware
app.use(helmet({
    contentSecurityPolicy: false, // Disable for Flutter Web
}));

// Rate limiting
const limiter = rateLimit({
    windowMs: 15 * 60 * 1000, // 15 minutes
    max: 1000 // Increase limit for web assets
});
app.use(limiter);

// CORS configuration for local network - UPDATED
app.use(cors({
    origin: function (origin, callback) {
        // Allow requests with no origin (like mobile apps or curl requests)
        if (!origin) return callback(null, true);

        // Check if origin matches any allowed pattern
        const isAllowed = allowedOrigins.some(allowed => {
            if (typeof allowed === 'string') {
                return allowed === origin;
            } else if (allowed instanceof RegExp) {
                return allowed.test(origin);
            }
            return false;
        });
        if (isAllowed) {
            console.log('✅ CORS allowed for origin:', origin);
            return callback(null, true);
        } else {
            console.log('❌ CORS blocked origin:', origin);
            const msg = 'The CORS policy for this site does not allow access from the specified Origin.';
            return callback(new Error(msg), false);
        }
    },
    credentials: true,
    methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization', 'X-Requested-With']
}));

// Handle preflight requests
app.options('*', cors());

// Body parsing middleware
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true }));

// Serve static files from Flutter Web build
const flutterBuildPath = path.join(__dirname, '../hospital_management_client/build/web');
console.log('Serving Flutter build from:', flutterBuildPath);

// Serve static files with proper caching and MIME types
app.use(express.static(flutterBuildPath, {
    index: false,
    etag: true,
    lastModified: true,
    maxAge: '1h',
    setHeaders: (res, path) => {
        if (path.endsWith('.js')) {
            res.setHeader('Content-Type', 'application/javascript');
        } else if (path.endsWith('.css')) {
            res.setHeader('Content-Type', 'text/css');
        } else if (path.endsWith('.wasm')) {
            res.setHeader('Content-Type', 'application/wasm');
        }
    }
}));

// API routes
app.use('/api/auth', authRoutes);
app.use('/api/patients', patientRoutes);
app.use('/api/appointments', appointmentRoutes);
app.use('/api/laboratory', laboratoryRoutes);
app.use('/api/billing', billingRoutes);
app.use('/api/hr', hrRoutes);
app.use('/api/reports', reportsRoutes);
app.use('/api/settings', settingsRoutes);

// Health check endpoint
app.get('/api/health', (req, res) => {
    res.json({
        status: 'OK',
        message: 'Hospital Management System API is running',
        timestamp: new Date().toISOString()
    });
});

// Serve Flutter Web app for all other routes
app.get('*', (req, res) => {
    const indexPath = path.join(flutterBuildPath, 'index.html');
    console.log('Serving index.html from:', indexPath);
    res.sendFile(indexPath);
});

// Error handling middleware
app.use((error, req, res, next) => {
    console.error('Error:', error);

    // Handle CORS errors specifically
    if (error.message.includes('CORS')) {
        return res.status(403).json({
            error: 'CORS Error',
            message: error.message
        });
    }

    res.status(500).json({ error: 'Internal server error' });
});

// 404 handler for API routes only
app.use('/api/*', (req, res) => {
    res.status(404).json({ error: 'API endpoint not found' });
});

// Initialize database and start server
const startServer = async () => {
    try {
        await initDatabase();
        console.log('Database initialized successfully');

        app.listen(PORT, '0.0.0.0', () => {
            console.log(`Hospital Management Server running on port ${PORT}`);
            console.log(`Local: http://localhost:${PORT}`);
            console.log(`Network: http://YOUR_LOCAL_IP:${PORT}`);
            console.log('\n📱 Access the system at:');
            console.log(`   Local: http://localhost:${PORT}`);
            console.log(`   Network: Use your computer's IP address`);
            console.log('\n🔑 Default Login:');
            console.log('   Username: admin');
            console.log('   Password: admin123');
            console.log('\n🌐 CORS Configuration:');
            console.log('   Allowing all localhost ports for Flutter Web development');

            // Log the actual network IPs
            console.log('\n🌐 Network IPs:');
            for (const interfaceName in interfaces) {
                for (const interface of interfaces[interfaceName]) {
                    if (interface.family === 'IPv4' && !interface.internal) {
                        console.log(`   http://${interface.address}:${PORT}`);
                    }
                }
            }
        });
    } catch (error) {
        console.error('Failed to start server:', error);
        process.exit(1);
    }
};

startServer();

module.exports = app;