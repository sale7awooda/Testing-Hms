const express = require('express');
const router = express.Router();
const hrController = require('../controllers/hrController');
const { authenticate } = require('../middleware/auth');
const { checkPermission } = require('../middleware/permissions');

// Request logging middleware
const requestLogger = (req, res, next) => {
  console.log('👥 HR route accessed:', {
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
  // Employees
  {
    path: '/employees',
    method: 'post',
    controller: hrController.createEmployee,
    permissions: ['hr', 'create']
  },
  {
    path: '/employees',
    method: 'get',
    controller: hrController.getEmployees,
    permissions: ['hr', 'view']
  },
  // Attendance
  {
    path: '/attendance',
    method: 'post',
    controller: hrController.markAttendance,
    permissions: ['hr', 'create']
  },
  {
    path: '/attendance',
    method: 'get',
    controller: hrController.getAttendance,
    permissions: ['hr', 'view']
  },
  {
    path: '/attendance/:id',
    method: 'put',
    controller: hrController.updateAttendance,
    permissions: ['hr', 'edit']
  },
  {
    path: '/attendance/summary',
    method: 'get',
    controller: hrController.getAttendanceSummary,
    permissions: ['hr', 'view']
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