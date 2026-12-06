const bcrypt = require('bcryptjs');
const prisma = require('../config/prisma');

const VALID_ORDER_STATUSES = [
    'PENDING',
    'PICKED_UP',
    'WASHING',
    'DRYING',
    'IRONING',
    'READY',
    'DELIVERED',
    'CANCELLED',
];

// Helper membuat kode order unik (contoh: LT-20261206-4821)
const generateOrderCode = () => {
    const datePart = new Date().toISOString().slice(0, 10).replace(/-/g, '');
    const randomPart = Math.floor(1000 + Math.random() * 9000);
    return `LT-${datePart}-${randomPart}`;
};

// 1. Buat Order Baru (Bisa oleh CUSTOMER maupun OWNER/STAFF kasir)
const createOrder = async (req, res) => {
    try {
        const { items, notes, paymentStatus } = req.body;

        if (!Array.isArray(items) || items.length === 0) {
            return res.status(400).json({
                status: 'ERROR',
                message: 'Minimal harus memilih 1 layanan laundry.',
            });
        }

        let targetTenantId;
        let targetCustomerId;

        if (req.user.role === 'CUSTOMER') {
            targetTenantId = req.body.tenantId;
            targetCustomerId = req.user.userId;

            if (!targetTenantId) {
                return res.status(400).json({
                    status: 'ERROR',
                    message: 'Outlet laundry (tenantId) wajib dipilih.',
                });
            }
        } else if (req.user.role === 'OWNER' || req.user.role === 'STAFF') {
            targetTenantId = req.user.tenantId;
            targetCustomerId = req.body.customerId;

            // Jika kasir menginput data pelanggan baru tanpa customerId
            if (!targetCustomerId && req.body.customerEmail) {
                let customer = await prisma.user.findUnique({
                    where: { email: req.body.customerEmail },
                });

                if (!customer) {
                    const defaultPassword = await bcrypt.hash('customer123', 10);
                    customer = await prisma.user.create({
                        data: {
                            name: req.body.customerName || 'Pelanggan Outlet',
                            email: req.body.customerEmail,
                            phone: req.body.customerPhone || null,
                            password: defaultPassword,
                            role: 'CUSTOMER',
                        },
                    });
                }
                targetCustomerId = customer.id;
            }

            if (!targetCustomerId) {
                return res.status(400).json({
                    status: 'ERROR',
                    message: 'Data pelanggan (customerId atau customerEmail) wajib diisi.',
                });
            }
        } else {
            return res.status(403).json({
                status: 'ERROR',
                message: 'Role tidak diizinkan membuat order.',
            });
        }

        // Validasi outlet aktif
        const tenant = await prisma.tenant.findFirst({
            where: { id: targetTenantId, isActive: true },
        });

        if (!tenant) {
            return res.status(404).json({
                status: 'ERROR',
                message: 'Outlet laundry tidak ditemukan atau tidak aktif.',
            });
        }

        // Ambil harga resmi dari database berdasarkan tenantId (mencegah manipulasi harga)
        const serviceIds = items.map((item) => item.serviceId);
        const services = await prisma.service.findMany({
            where: {
                id: { in: serviceIds },
                tenantId: targetTenantId,
                isActive: true,
            },
        });

        if (services.length !== serviceIds.length) {
            return res.status(400).json({
                status: 'ERROR',
                message: 'Satu atau lebih layanan tidak valid di outlet ini.',
            });
        }

        const serviceMap = new Map(services.map((s) => [s.id, s]));
        let totalPrice = 0;

        const preparedItems = items.map((item) => {
            const qty = Number(item.quantity);
            if (!qty || qty <= 0) {
                throw new Error('Kuantitas/berat layanan harus lebih dari 0.');
            }
            const service = serviceMap.get(item.serviceId);
            const subtotal = Math.round(service.price * qty);
            totalPrice += subtotal;

            return {
                serviceId: service.id,
                quantity: qty,
                subtotal,
            };
        });

        const orderCode = generateOrderCode();
        const initialPaymentStatus =
            (req.user.role === 'OWNER' || req.user.role === 'STAFF') && paymentStatus === 'PAID'
                ? 'PAID'
                : 'UNPAID';

        // Simpan Order, OrderItem, dan riwayat OrderTracking pertama secara atomik
        const newOrder = await prisma.$transaction(async (tx) => {
            return tx.order.create({
                data: {
                    orderCode,
                    tenantId: targetTenantId,
                    customerId: targetCustomerId,
                    status: 'PENDING',
                    paymentStatus: initialPaymentStatus,
                    totalPrice,
                    notes: notes || null,
                    items: {
                        create: preparedItems,
                    },
                    trackings: {
                        create: {
                            status: 'PENDING',
                            note: 'Pesanan berhasil dibuat dan menunggu diproses.',
                            updatedById: req.user.userId,
                        },
                    },
                },
                include: {
                    tenant: { select: { id: true, name: true, address: true, phone: true } },
                    customer: { select: { id: true, name: true, email: true, phone: true } },
                    items: {
                        include: {
                            service: { select: { id: true, name: true, price: true, unit: true } },
                        },
                    },
                    trackings: {
                        orderBy: { createdAt: 'asc' },
                    },
                },
            });
        });

        res.status(201).json({
            status: 'OK',
            message: 'Order laundry berhasil dibuat.',
            data: newOrder,
        });
    } catch (error) {
        res.status(400).json({
            status: 'ERROR',
            message: error.message || 'Gagal membuat order.',
        });
    }
};

// 2. Ambil Daftar Order (Terisolasi otomatis berdasarkan Role & Tenant)
const getOrders = async (req, res) => {
    try {
        const { status, paymentStatus } = req.query;
        const whereClause = {};

        if (req.user.role === 'CUSTOMER') {
            whereClause.customerId = req.user.userId;
        } else if (req.user.role === 'OWNER' || req.user.role === 'STAFF') {
            whereClause.tenantId = req.user.tenantId;
        }

        if (status && VALID_ORDER_STATUSES.includes(status)) {
            whereClause.status = status;
        }
        if (paymentStatus && ['UNPAID', 'PAID'].includes(paymentStatus)) {
            whereClause.paymentStatus = paymentStatus;
        }

        const orders = await prisma.order.findMany({
            where: whereClause,
            include: {
                tenant: { select: { id: true, name: true } },
                customer: { select: { id: true, name: true, phone: true } },
                items: {
                    include: {
                        service: { select: { name: true, unit: true } },
                    },
                },
            },
            orderBy: { createdAt: 'desc' },
        });

        res.json({
            status: 'OK',
            data: orders,
        });
    } catch (error) {
        res.status(500).json({
            status: 'ERROR',
            message: 'Gagal mengambil daftar order.',
            error: error.message,
        });
    }
};

// 3. Detail Lengkap Order & Timeline Tracking
const getOrderById = async (req, res) => {
    try {
        const { id } = req.params;

        const order = await prisma.order.findUnique({
            where: { id },
            include: {
                tenant: { select: { id: true, name: true, address: true, phone: true } },
                customer: { select: { id: true, name: true, email: true, phone: true } },
                items: {
                    include: {
                        service: { select: { id: true, name: true, price: true, unit: true, estimatedHours: true } },
                    },
                },
                trackings: {
                    include: {
                        updatedBy: { select: { id: true, name: true, role: true } },
                    },
                    orderBy: { createdAt: 'asc' },
                },
            },
        });

        if (!order) {
            return res.status(404).json({
                status: 'ERROR',
                message: 'Order tidak ditemukan.',
            });
        }

        // Validasi hak akses lintas user/tenant
        const isOwnerOrStaff =
            (req.user.role === 'OWNER' || req.user.role === 'STAFF') &&
            order.tenantId === req.user.tenantId;
        const isCustomer = req.user.role === 'CUSTOMER' && order.customerId === req.user.userId;

        if (!isOwnerOrStaff && !isCustomer) {
            return res.status(403).json({
                status: 'ERROR',
                message: 'Anda tidak memiliki akses ke order ini.',
            });
        }

        res.json({
            status: 'OK',
            data: order,
        });
    } catch (error) {
        res.status(500).json({
            status: 'ERROR',
            message: 'Gagal mengambil detail order.',
            error: error.message,
        });
    }
};

// 4. Update Status Pengerjaan + Catat Riwayat Tracking (Khusus OWNER & STAFF)
const updateOrderStatus = async (req, res) => {
    try {
        const { id } = req.params;
        const { status, note } = req.body;

        if (!status || !VALID_ORDER_STATUSES.includes(status)) {
            return res.status(400).json({
                status: 'ERROR',
                message: `Status tidak valid. Pilihan: ${VALID_ORDER_STATUSES.join(', ')}`,
            });
        }

        const existingOrder = await prisma.order.findFirst({
            where: { id, tenantId: req.user.tenantId },
        });

        if (!existingOrder) {
            return res.status(404).json({
                status: 'ERROR',
                message: 'Order tidak ditemukan di outlet Anda.',
            });
        }

        const updatedOrder = await prisma.$transaction(async (tx) => {
            return tx.order.update({
                where: { id },
                data: {
                    status,
                    trackings: {
                        create: {
                            status,
                            note: note || `Status diperbarui menjadi ${status}`,
                            updatedById: req.user.userId,
                        },
                    },
                },
                include: {
                    trackings: {
                        orderBy: { createdAt: 'asc' },
                    },
                },
            });
        });

        res.json({
            status: 'OK',
            message: `Status order berhasil diperbarui menjadi ${status}.`,
            data: updatedOrder,
        });
    } catch (error) {
        res.status(500).json({
            status: 'ERROR',
            message: 'Gagal memperbarui status order.',
            error: error.message,
        });
    }
};

// 5. Update Status Pembayaran (Khusus OWNER & STAFF)
const updatePaymentStatus = async (req, res) => {
    try {
        const { id } = req.params;
        const { paymentStatus } = req.body;

        if (!paymentStatus || !['UNPAID', 'PAID'].includes(paymentStatus)) {
            return res.status(400).json({
                status: 'ERROR',
                message: 'Status pembayaran harus UNPAID atau PAID.',
            });
        }

        const existingOrder = await prisma.order.findFirst({
            where: { id, tenantId: req.user.tenantId },
        });

        if (!existingOrder) {
            return res.status(404).json({
                status: 'ERROR',
                message: 'Order tidak ditemukan di outlet Anda.',
            });
        }

        const updated = await prisma.order.update({
            where: { id },
            data: { paymentStatus },
        });

        res.json({
            status: 'OK',
            message: `Status pembayaran diubah menjadi ${paymentStatus}.`,
            data: updated,
        });
    } catch (error) {
        res.status(500).json({
            status: 'ERROR',
            message: 'Gagal memperbarui status pembayaran.',
            error: error.message,
        });
    }
};

// 6. Lacak Order Publik via Kode Resi (orderCode) tanpa perlu login
const trackOrderByCode = async (req, res) => {
    try {
        const { orderCode } = req.params;

        const order = await prisma.order.findUnique({
            where: { orderCode },
            select: {
                orderCode: true,
                status: true,
                paymentStatus: true,
                totalPrice: true,
                notes: true,
                createdAt: true,
                updatedAt: true,
                tenant: { select: { name: true, address: true, phone: true } },
                items: {
                    select: {
                        quantity: true,
                        subtotal: true,
                        service: { select: { name: true, unit: true } },
                    },
                },
                trackings: {
                    select: {
                        status: true,
                        note: true,
                        createdAt: true,
                    },
                    orderBy: { createdAt: 'asc' },
                },
            },
        });

        if (!order) {
            return res.status(404).json({
                status: 'ERROR',
                message: 'Kode order tidak ditemukan.',
            });
        }

        res.json({
            status: 'OK',
            data: order,
        });
    } catch (error) {
        res.status(500).json({
            status: 'ERROR',
            message: 'Gagal melacak order.',
            error: error.message,
        });
    }
};

module.exports = {
    createOrder,
    getOrders,
    getOrderById,
    updateOrderStatus,
    updatePaymentStatus,
    trackOrderByCode,
};