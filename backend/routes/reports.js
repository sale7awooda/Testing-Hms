const express = require('express');
const router = express.Router();
const reportsController = require('../controllers/reportsController');
const { authenticate } = require('../middleware/auth');
const { checkPermission } = require('../middleware/permissions');

// Request logging middleware
const requestLogger = (req, res, next) => {
  console.log('📊 Reports route accessed:', {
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
  {
    path: '/dashboard-stats',
    method: 'get',
    controller: reportsController.getDashboardStats,
    permissions: ['reports', 'view']
  },
  {
    path: '/patients',
    method: 'get',
    controller: reportsController.getPatientReports,
    permissions: ['reports', 'view']
  },
  {
    path: '/financial',
    method: 'get',
    controller: reportsController.getFinancialReports,
    permissions: ['reports', 'view']
  },
  {
    path: '/laboratory',
    method: 'get',
    controller: reportsController.getLabReports,
    permissions: ['reports', 'view']
  },
  {
    path: '/appointments',
    method: 'get',
    controller: reportsController.getAppointmentReports,
    permissions: ['reports', 'view']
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