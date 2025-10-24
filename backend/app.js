// app.js
const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const rateLimit = require('express-rate-limit');
const path = require('path');
const fs = require('fs'); // ADD THIS IMPORT
const { initDatabase } = require('./config/database');

// Import all routes
const authRoutes = require('./routes/auth');
const patientRoutes = require('./routes/patients');
const appointmentRoutes = require('./routes/appointments');
const laboratoryRoutes = require('./routes/laboratory');
const billingRoutes = require('./routes/billingRoutes');
const hrRoutes = require('./routes/hr');
const reportsRoutes = require('./routes/reports');
const settingsRoutes = require('./routes/settings');
const medicalProfessionalsRoutes = require('./routes/medicalProfessionals');

// Import new patient journey routes
const admissionRoutes = require('./routes/admissionRoutes');
const operationRoutes = require('./routes/operationRoutes');
const nurseRoutes = require('./routes/nurseRoutes');
const paymentRoutes = require('./routes/paymentRoutes');

const app = express();
const PORT = process.env.PORT || 5001;

// Configuration
const CONFIG = {
    RATE_LIMIT: {
        windowMs: 15 * 60 * 1000, // 15 minutes
        max: 1000
    },
    STATIC_FILE_CACHE: '1h',
    BODY_PARSER_LIMIT: '10mb'
};

// Network configuration
const os = require('os');
const interfaces = os.networkInterfaces();

// Enhanced CORS configuration for development and production
const configureCorsOrigins = () => {
    const origins = [
        // Development servers
        'http://localhost:3000',
        'http://localhost:5000',
        'http://localhost:5001',
        'http://localhost:8080',
        'http://localhost:8081',
        'http://localhost:8000',
        'http://localhost:9000',
        'http://127.0.0.1:3000',
        'http://127.0.0.1:5000',
        'http://127.0.0.1:5001',
        'http://127.0.0.1:8080',
        'http://127.0.0.1:8081',
        'http://127.0.0.1:8000',
        'http://127.0.0.1:9000',

        // Development patterns
        /http:\/\/localhost:\d+/,
        /http:\/\/127.0.0.1:\d+/,
    ];

    // Add production domains if needed
    if (process.env.NODE_ENV === 'production') {
        origins.push(
            'https://your-production-domain.com',
            'https://www.your-production-domain.com'
        );
    }

    // Add dynamic local IPs for network access
    for (const interfaceName in interfaces) {
        for (const interface of interfaces[interfaceName]) {
            if (interface.family === 'IPv4' && !interface.internal) {
                origins.push(
                    `http://${interface.address}:3000`,
                    `http://${interface.address}:5000`,
                    `http://${interface.address}:5001`,
                    `http://${interface.address}:8080`,
                    `http://${interface.address}:8081`
                );
                origins.push(new RegExp(`http://${interface.address}:\\d+`));
            }
        }
    }

    return origins;
};

const allowedOrigins = configureCorsOrigins();

// Security middleware
app.use(helmet({
    contentSecurityPolicy: false, // Disable for Flutter Web compatibility
    crossOriginEmbedderPolicy: false
}));

// Rate limiting
const limiter = rateLimit(CONFIG.RATE_LIMIT);
app.use(limiter);

// Enhanced CORS configuration
app.use(cors({
    origin: (origin, callback) => {
        // Allow requests with no origin (mobile apps, curl, etc.)
        if (!origin) return callback(null, true);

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
            callback(null, true);
        } else {
            console.log('❌ CORS blocked origin:', origin);
            callback(new Error('CORS policy: Origin not allowed'), false);
        }
    },
    credentials: true,
    methods: ['GET', 'POST', 'PUT', 'DELETE', 'PATCH', 'OPTIONS'],
    allowedHeaders: [
        'Content-Type',
        'Authorization',
        'X-Requested-With',
        'Accept',
        'Origin',
        'Cache-Control'
    ],
    exposedHeaders: [
        'Content-Range',
        'X-Content-Range'
    ],
    maxAge: 86400 // 24 hours
}));

// Handle preflight requests globally
app.options('*', cors());

// Body parsing middleware
app.use(express.json({ limit: CONFIG.BODY_PARSER_LIMIT }));
app.use(express.urlencoded({ extended: true, limit: CONFIG.BODY_PARSER_LIMIT }));

// Request logging middleware
app.use((req, res, next) => {
    console.log(`${new Date().toISOString()} - ${req.method} ${req.path}`, {
        ip: req.ip,
        userAgent: req.get('User-Agent'),
        contentType: req.get('Content-Type')
    });
    next();
});

// Static file serving configuration
const configureStaticFiles = () => {
    const flutterBuildPath = path.join(__dirname, '../hospital_management_client/build/web');
    console.log('📁 Serving Flutter build from:', flutterBuildPath);

    return express.static(flutterBuildPath, {
        index: false,
        etag: true,
        lastModified: true,
        maxAge: CONFIG.STATIC_FILE_CACHE,
        setHeaders: (res, filePath) => {
            // Set proper MIME types for Flutter Web assets
            if (filePath.endsWith('.js')) {
                res.setHeader('Content-Type', 'application/javascript');
            } else if (filePath.endsWith('.css')) {
                res.setHeader('Content-Type', 'text/css');
            } else if (filePath.endsWith('.wasm')) {
                res.setHeader('Content-Type', 'application/wasm');
            } else if (filePath.endsWith('.png')) {
                res.setHeader('Content-Type', 'image/png');
            } else if (filePath.endsWith('.jpg') || filePath.endsWith('.jpeg')) {
                res.setHeader('Content-Type', 'image/jpeg');
            }
        }
    });
};

// Only serve static files if Flutter build exists
const flutterBuildPath = path.join(__dirname, '../hospital_management_client/build/web');
if (fs.existsSync(flutterBuildPath)) {
    app.use(configureStaticFiles());
    console.log('✅ Flutter static files enabled');
} else {
    console.log('⚠️  Flutter build not found, static files disabled');
}

// API Route groups
const apiRoutes = [
    // Core system routes
    { path: '/auth', router: authRoutes },
    { path: '/patients', router: patientRoutes },
    { path: '/appointments', router: appointmentRoutes },
    { path: '/laboratory', router: laboratoryRoutes },
    { path: '/billing', router: billingRoutes },
    { path: '/hr', router: hrRoutes },
    { path: '/reports', router: reportsRoutes },
    { path: '/settings', router: settingsRoutes },
    { path: '/medical-professionals', router: medicalProfessionalsRoutes},
    
    // New patient journey routes
    { path: '/admissions', router: admissionRoutes },
    { path: '/operations', router: operationRoutes },
    { path: '/nurses', router: nurseRoutes },
    { path: '/payments', router: paymentRoutes }
];

// Register all API routes
apiRoutes.forEach(route => {
    app.use(`/api${route.path}`, route.router);
    console.log(`✅ Registered API route: /api${route.path}`);
});

// Health check endpoint with system info
app.get('/api/health', (req, res) => {
    res.json({
        status: 'OK',
        message: 'Hospital Management System API is running',
        version: '1.0.0',
        timestamp: new Date().toISOString(),
        environment: process.env.NODE_ENV || 'development',
        routes: apiRoutes.map(r => `/api${r.path}`),
        uptime: process.uptime()
    });
});

// System info endpoint
app.get('/api/system/info', (req, res) => {
    res.json({
        server: {
            nodeVersion: process.version,
            platform: process.platform,
            memory: process.memoryUsage(),
            uptime: process.uptime()
        },
        database: {
            type: 'SQLite',
            status: 'connected'
        },
        features: {
            patientManagement: true,
            appointmentScheduling: true,
            billingSystem: true,
            laboratory: true,
            admissions: true,
            operations: true,
            nurseManagement: true,
            paymentProcessing: true,
            reporting: true
        }
    });
});

// Serve Flutter Web app for all non-API routes (only if build exists)
app.get('*', (req, res, next) => {
    // Skip API routes
    if (req.path.startsWith('/api/')) {
        return next();
    }
    
    const indexPath = path.join(__dirname, '../hospital_management_client/build/web', 'index.html');
    
    if (fs.existsSync(indexPath)) {
        res.sendFile(indexPath, (err) => {
            if (err) {
                console.error('Error serving index.html:', err);
                res.status(404).json({ 
                    error: 'Frontend application not found',
                    message: 'Flutter web build is not available. Please build the Flutter project first.',
                    buildInstructions: 'Run: flutter build web --release in the hospital_management_client directory'
                });
            }
        });
    } else {
        res.status(404).json({
            error: 'Frontend not built',
            message: 'Flutter web application is not built yet.',
            instructions: {
                step1: 'cd ../hospital_management_client',
                step2: 'flutter clean && flutter pub get',
                step3: 'flutter build web --release',
                step4: 'Restart the server'
            },
            api: {
                message: 'API is running correctly',
                health: '/api/health',
                endpoints: apiRoutes.map(r => `/api${r.path}`)
            }
        });
    }
});

// Enhanced error handling middleware
app.use((error, req, res, next) => {
    console.error('🚨 Error:', {
        message: error.message,
        stack: error.stack,
        url: req.url,
        method: req.method,
        ip: req.ip
    });

    // CORS errors
    if (error.message.includes('CORS')) {
        return res.status(403).json({
            error: 'CORS Error',
            message: 'Cross-Origin Request Blocked',
            details: error.message
        });
    }

    // Database errors
    if (error.code && error.code.startsWith('SQLITE_')) {
        return res.status(500).json({
            error: 'Database Error',
            message: 'A database error occurred',
            code: error.code
        });
    }

    // Validation errors
    if (error.name === 'ValidationError') {
        return res.status(400).json({
            error: 'Validation Error',
            message: error.message,
            details: error.details
        });
    }

    // Default error response
    res.status(500).json({
        error: 'Internal Server Error',
        message: process.env.NODE_ENV === 'production' 
            ? 'Something went wrong' 
            : error.message,
        ...(process.env.NODE_ENV === 'development' && { stack: error.stack })
    });
});

// 404 handler for API routes
app.use('/api/*', (req, res) => {
    res.status(404).json({
        error: 'Endpoint Not Found',
        message: `API endpoint ${req.method} ${req.originalUrl} does not exist`,
        availableEndpoints: apiRoutes.map(r => `/api${r.path}`)
    });
});

// Graceful shutdown handling
const gracefulShutdown = (signal) => {
    console.log(`\n📢 Received ${signal}. Starting graceful shutdown...`);
    
    if (server) {
        server.close((err) => {
            if (err) {
                console.error('Error during shutdown:', err);
                process.exit(1);
            }
            
            console.log('✅ HTTP server closed.');
            console.log('👋 Hospital Management System shut down gracefully.');
            process.exit(0);
        });

        // Force close after 10 seconds
        setTimeout(() => {
            console.log('⚠️  Forcing shutdown after timeout');
            process.exit(1);
        }, 10000);
    } else {
        process.exit(0);
    }
};

// Initialize and start server
const startServer = async () => {
    try {
        console.log('🚀 Initializing Hospital Management System...');
        
        // Initialize database (this now includes all default data)
        await initDatabase();
        console.log('✅ Database initialized successfully');

        // Start server
        const server = app.listen(PORT, '0.0.0.0', () => {
            console.log('\n🏥 Hospital Management System Started Successfully!');
            console.log('='.repeat(60));
            console.log(`📍 Server running on port: ${PORT}`);
            console.log(`🌐 Environment: ${process.env.NODE_ENV || 'development'}`);
            console.log(`📊 API Routes: ${apiRoutes.length} routes registered`);
            
            console.log('\n🔗 Access URLs:');
            console.log(`   Local:  http://localhost:${PORT}`);
            
            // Log network IPs
            console.log('\n🌍 Network Access:');
            for (const interfaceName in interfaces) {
                for (const interface of interfaces[interfaceName]) {
                    if (interface.family === 'IPv4' && !interface.internal) {
                        console.log(`   http://${interface.address}:${PORT}`);
                    }
                }
            }

            console.log('\n📋 Available Services:');
            console.log('   ✅ Patient Registration & Management');
            console.log('   ✅ Appointment Scheduling');
            console.log('   ✅ Admission & Discharge');
            console.log('   ✅ Operation Theater Management');
            console.log('   ✅ Nurse Assignment & Management');
            console.log('   ✅ Billing & Payment Processing');
            console.log('   ✅ Laboratory Management');
            console.log('   ✅ HR & Staff Management');
            console.log('   ✅ Reports & Analytics');
            console.log('   ✅ System Settings');

            console.log('\n👥 Default Users:');
            console.log('   🔑 Admin: admin / admin123');
            console.log('   📞 Reception: reception / Reception123');
            console.log('   👨‍⚕️ Doctor: drjohn / Doctor123');
            console.log('   👩‍⚕️ Nurse: nurseemily / Nurse123');
            console.log('   🔬 Lab Tech: labtech / Labtech123');

            console.log('\n⚡ Health Check:');
            console.log(`   http://localhost:${PORT}/api/health`);

            console.log('\n📚 API Documentation:');
            console.log(`   All endpoints available at: http://localhost:${PORT}/api/`);
            
            console.log('='.repeat(60));
        });

        // Setup graceful shutdown
        process.on('SIGTERM', () => gracefulShutdown('SIGTERM'));
        process.on('SIGINT', () => gracefulShutdown('SIGINT'));

        return server;

    } catch (error) {
        console.error('💥 Failed to start server:', error);
        process.exit(1);
    }
};

// Start the application
let server;
startServer().then(s => {
    server = s;
});

module.exports = { app, server };