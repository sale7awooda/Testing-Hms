const express = require('express');
const router = express.Router();
const authController = require('../controllers/authController');
const { authenticate } = require('../middleware/auth');
const { checkPermission } = require('../middleware/permissions');

// Request logging middleware
const requestLogger = (req, res, next) => {
  console.log('🔐 Auth route accessed:', {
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

// Route definitions - UPDATED TO USE PERMISSIONS SYSTEM
const routes = [
  {
    path: '/login',
    method: 'post',
    controller: authController.login,
    permissions: null // No authentication required for login
  },
  {
    path: '/users',
    method: 'post',
    controller: authController.createUser,
    permissions: ['settings', 'create']
  },
  {
    path: '/users',
    method: 'get',
    controller: authController.getUsers,
    permissions: ['settings', 'view']
  },
  {
    path: '/me',
    method: 'get',
    controller: authController.getCurrentUser,
    permissions: null // Any authenticated user can get their own info
  }
];

// Register routes
routes.forEach(route => {
  const middlewares = [];
  
  // Add authentication for all routes except login
  if (route.path !== '/login') {
    middlewares.push(authenticate);
  }
  
  // Add permission check if specified
  if (route.permissions) {
    middlewares.push(checkPermission(...route.permissions));
  }
  
  middlewares.push(route.controller);
  
  router[route.method](route.path, ...middlewares);
});

module.exports = router;