const express = require('express');
const router = express.Router();
const operationController = require('../controllers/operationController');
const { authenticate } = require('../middleware/auth');
const { checkPermission } = require('../middleware/permissions');

// Request logging middleware
const requestLogger = (req, res, next) => {
  console.log('🔪 Operations route accessed:', {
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

// Route definitions - UPDATED MODULE NAME TO 'operations'
const routes = [
  {
    path: '/stats',
    method: 'get',
    controller: operationController.getOperationStats,
    permissions: ['operations', 'view']
  },
  {
    path: '/',
    method: 'post',
    controller: operationController.scheduleOperation,
    permissions: ['operations', 'create']
  },
  {
    path: '/',
    method: 'get',
    controller: operationController.getOperations,
    permissions: ['operations', 'view']
  },
  {
    path: '/:id/status',
    method: 'put',
    controller: operationController.updateOperationStatus,
    permissions: ['operations', 'edit']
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