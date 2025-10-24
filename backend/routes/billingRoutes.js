const express = require('express');
const router = express.Router();
const billingController = require('../controllers/billingController');
const { authMiddleware } = require('../middleware/auth');
const { checkPermission } = require('../middleware/permissions');

// Request logging middleware
const requestLogger = (req, res, next) => {
  console.log('🏥 Billing route accessed:', {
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

// Route definitions
const routes = [
  {
    path: '/stats',
    method: 'get',
    controller: billingController.getBillingStats,
    permissions: ['billing', 'view']
  },
  {
    path: '/',
    method: 'post',
    controller: billingController.createBill,
    permissions: ['billing', 'create']
  },
  {
    path: '/',
    method: 'get',
    controller: billingController.getBills,
    permissions: ['billing', 'view']
  },
  {
    path: '/:id/details',
    method: 'get',
    controller: billingController.getBillDetails,
    permissions: ['billing', 'view']
  },
  {
    path: '/:id/status',
    method: 'put',
    controller: billingController.updateBillStatus,
    permissions: ['billing', 'edit']
  }
];

// Register routes
routes.forEach(route => {
  const middlewares = [authMiddleware];
  
  if (route.permissions) {
    middlewares.push(checkPermission(...route.permissions));
  }
  
  middlewares.push(route.controller);
  
  router[route.method](route.path, ...middlewares);
});

module.exports = router;