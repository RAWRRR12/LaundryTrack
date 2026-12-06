const express = require('express');
const router = express.Router();
const {
    createOrder,
    getOrders,
    getOrderById,
    updateOrderStatus,
    updatePaymentStatus,
    trackOrderByCode,
} = require('../controllers/orderController');
const {
    authenticate,
    authorizeRoles,
    requireTenant,
} = require('../middlewares/authMiddleware');

// Lacak resi publik via orderCode (tanpa login)
router.get('/track/:orderCode', trackOrderByCode);

// Endpoint terproteksi JWT
router.post('/', authenticate, authorizeRoles('OWNER', 'STAFF', 'CUSTOMER'), createOrder);
router.get('/', authenticate, authorizeRoles('OWNER', 'STAFF', 'CUSTOMER'), getOrders);
router.get('/:id', authenticate, authorizeRoles('OWNER', 'STAFF', 'CUSTOMER'), getOrderById);

// Update status & pembayaran (Khusus internal outlet)
router.patch('/:id/status', authenticate, requireTenant, authorizeRoles('OWNER', 'STAFF'), updateOrderStatus);
router.patch('/:id/payment', authenticate, requireTenant, authorizeRoles('OWNER', 'STAFF'), updatePaymentStatus);

module.exports = router;