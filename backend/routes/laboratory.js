const express = require('express');
const router = express.Router();
const laboratoryController = require('../controllers/laboratoryController');
const { authenticate } = require('../middleware/auth');
const { checkPermission } = require('../middleware/permissions');

// Request logging middleware
const requestLogger = (req, res, next) => {
    console.log('🔬 Laboratory route accessed:', {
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

// Route definitions - UPDATED MODULE NAME TO 'laboratory'
const routes = [
    // Test Types
    {
        path: '/test-types',
        method: 'post',
        controller: laboratoryController.createTestType,
        permissions: ['laboratory', 'create']
    },
    {
        path: '/test-types',
        method: 'get',
        controller: laboratoryController.getTestTypes,
        permissions: ['laboratory', 'view']
    },
    {
        path: '/test-types/:id',
        method: 'put',
        controller: laboratoryController.updateTestType,
        permissions: ['laboratory', 'edit']
    },
    // Lab Tests
    {
        path: '/tests',
        method: 'post',
        controller: laboratoryController.createLabTest,
        permissions: ['laboratory', 'create']
    },
    {
        path: '/tests',
        method: 'get',
        controller: laboratoryController.getLabTests,
        permissions: ['laboratory', 'view']
    },
    {
        path: '/tests/:id',
        method: 'get',
        controller: laboratoryController.getLabTest,
        permissions: ['laboratory', 'view']
    },
    {
        path: '/tests/:id',
        method: 'put',
        controller: laboratoryController.updateLabTest,
        permissions: ['laboratory', 'edit']
    },
    {
        path: '/categories',
        method: 'get',
        controller: laboratoryController.getTestCategories,
        permissions: ['laboratory', 'view']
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