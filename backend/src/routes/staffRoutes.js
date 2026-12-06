const express = require('express');
const router = express.Router();
const { createStaff, getMyStaff } = require('../controllers/staffController');
const {
    authenticate,
    authorizeRoles,
    requireTenant,
} = require('../middlewares/authMiddleware');

router.use(authenticate, requireTenant, authorizeRoles('OWNER'));

router.get('/', getMyStaff);
router.post('/', createStaff);

module.exports = router;