const express = require('express');
const router = express.Router();
const nurseServicesController = require('../controllers/nurseServicesController');
const { authenticate } = require('../middleware/auth');
const { checkPermission } = require('../middleware/permissions');

const routes = [
  {
    path: '/',
    method: 'get',
    controller: nurseServicesController.getNurseServices,
    permissions: ['patients', 'view']
  },
  {
    path: '/:id',
    method: 'get',
    controller: nurseServicesController.getNurseServiceById,
    permissions: ['patients', 'view']
  },
  {
    path: '/',
    method: 'post',
    controller: nurseServicesController.createNurseService,
    permissions: ['hr', 'create']
  },
  {
    path: '/:id',
    method: 'put',
    controller: nurseServicesController.updateNurseService,
    permissions: ['hr', 'edit']
  },
  {
    path: '/:id',
    method: 'delete',
    controller: nurseServicesController.deleteNurseService,
    permissions: ['hr', 'delete']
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