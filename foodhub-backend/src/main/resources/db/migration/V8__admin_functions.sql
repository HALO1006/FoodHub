-- Why an admin locked an account, or rejected or locked a restaurant
ALTER TABLE users ADD COLUMN status_reason TEXT;
ALTER TABLE restaurants ADD COLUMN status_reason TEXT;

-- Refunds are made by hand outside the system; this records who confirmed one and when
ALTER TABLE orders ADD COLUMN refunded_at TIMESTAMPTZ;
ALTER TABLE orders ADD COLUMN refunded_by UUID REFERENCES users(id) ON DELETE SET NULL;

-- Reports and the admin's order list read orders of every restaurant by time
CREATE INDEX idx_orders_placed_at ON orders (placed_at DESC);
