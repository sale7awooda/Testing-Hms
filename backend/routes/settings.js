const express = require('express');
const router = express.Router();
const settingsController = require('../controllers/settingsController');
const { authenticate } = require('../middleware/auth');
const { checkPermission } = require('../middleware/permissions');

// Request logging middleware
const requestLogger = (req, res, next) => {
    console.log('⚙️ Settings route accessed:', {
        method: req.method,
        path: req.path,
        user: req.user ? {
            id: req.user.id,
            username: req.user.username,
            role: req.user.role
        } : 'No user'
    });
    next();
};

router.use(requestLogger);

// Route definitions - UPDATED TO USE CONSISTENT PATTERN
const routes = [
    // System Settings
    {
        path: '/system',
        method: 'get',
        controller: settingsController.getSystemSettings,
        permissions: ['settings', 'view']
    },
    {
        path: '/system',
        method: 'put',
        controller: settingsController.updateSystemSettings,
        permissions: ['settings', 'edit']
    },
    // Departments
    {
        path: '/departments',
        method: 'get',
        controller: settingsController.getDepartments,
        permissions: ['settings', 'view']
    },
    {
        path: '/departments',
        method: 'post',
        controller: settingsController.createDepartment,
        permissions: ['settings', 'create']
    },
    {
        path: '/departments/:id',
        method: 'put',
        controller: settingsController.updateDepartment,
        permissions: ['settings', 'edit']
    },
    // Rooms
    {
        path: '/rooms',
        method: 'get',
        controller: settingsController.getRooms,
        permissions: ['settings', 'view']
    },
    {
        path: '/rooms',
        method: 'post',
        controller: settingsController.createRoom,
        permissions: ['settings', 'create']
    },
    {
        path: '/rooms/:id',
        method: 'put',
        controller: settingsController.updateRoom,
        permissions: ['settings', 'edit']
    }
];

// Register routes
routes.forEach(route => {
    const middlewares = [authenticate];

    if (route.permissions) {
        middlewares.push(checkPermission(...route.permissions));
    }

    middlewares.push(route.controller);

    router[route.method](route.path, ...middlewares);
});

module.exports = router;