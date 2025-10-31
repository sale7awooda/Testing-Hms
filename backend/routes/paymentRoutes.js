const express = require('express');
const router = express.Router();
const paymentController = require('../controllers/paymentController');
const { authenticate } = require('../middleware/auth');
const { checkPermission } = require('../middleware/permissions');

// Request logging middleware
const requestLogger = (req, res, next) => {
  console.log('💳 Payments route accessed:', {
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

// Route definitions - UPDATED MODULE NAME TO 'billing' (since payments are part of billing)
const routes = [
  {
    path: '/stats',
    method: 'get',
    controller: paymentController.getPaymentStats,
    permissions: ['billing', 'view']
  },
  {
    path: '/',
    method: 'post',
    controller: paymentController.processPayment,
    permissions: ['billing', 'create']
  },
  {
    path: '/',
    method: 'get',
    controller: paymentController.getPayments,
    permissions: ['billing', 'view']
  },
  {
    path: '/:id/receipt',
    method: 'get',
    controller: paymentController.generateReceipt,
    permissions: ['billing', 'view']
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