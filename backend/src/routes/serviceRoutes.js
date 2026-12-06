const express = require('express');
const router = express.Router();
const {
    getMyServices,
    getPublicServicesByTenant,
    createService,
    updateService,
} = require('../controllers/serviceController');
const {
    authenticate,
    authorizeRoles,
    requireTenant,
} = require('../middlewares/authMiddleware');

// Endpoint publik / customer untuk melihat layanan outlet tertentu
router.get('/outlet/:tenantId', getPublicServicesByTenant);

// Endpoint internal outlet (Owner & Staff)
router.get('/', authenticate, requireTenant, authorizeRoles('OWNER', 'STAFF'), getMyServices);
router.post('/', authenticate, requireTenant, authorizeRoles('OWNER'), createService);
router.put('/:id', authenticate, requireTenant, authorizeRoles('OWNER'), updateService);

module.exports = router;