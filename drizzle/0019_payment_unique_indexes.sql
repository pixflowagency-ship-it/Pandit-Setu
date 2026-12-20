CREATE UNIQUE INDEX IF NOT EXISTS idx_bookings_payment_id_unique ON bookings (payment_id) WHERE payment_id IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS idx_product_orders_razorpay_payment_id_unique ON product_orders (razorpay_payment_id) WHERE razorpay_payment_id IS NOT NULL;

