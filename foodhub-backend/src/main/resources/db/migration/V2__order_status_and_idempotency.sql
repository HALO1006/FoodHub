-- Order flow: add REJECTED, end at DELIVERED (COMPLETED is removed)
ALTER TABLE orders DROP CONSTRAINT IF EXISTS orders_status_check;
ALTER TABLE order_status_history DROP CONSTRAINT IF EXISTS order_status_history_from_status_check;
ALTER TABLE order_status_history DROP CONSTRAINT IF EXISTS order_status_history_to_status_check;

UPDATE orders SET status = 'DELIVERED' WHERE status = 'COMPLETED';
DELETE FROM order_status_history WHERE to_status = 'COMPLETED';

ALTER TABLE orders ADD CONSTRAINT orders_status_check CHECK (status IN (
    'PENDING', 'CONFIRMED', 'PREPARING', 'READY_FOR_PICKUP', 'PICKED_UP',
    'DELIVERING', 'DELIVERED', 'REJECTED', 'CANCELLED'
));

-- Retried checkout requests return the first order instead of creating another one
ALTER TABLE orders ADD COLUMN idempotency_key VARCHAR(100);
CREATE UNIQUE INDEX uq_orders_customer_idempotency_key
    ON orders (customer_id, idempotency_key) WHERE idempotency_key IS NOT NULL;

-- Databases started with an older build (ddl-auto: update) had these narrowed to VARCHAR(255)
ALTER TABLE users ALTER COLUMN avatar_url TYPE TEXT;
ALTER TABLE addresses ALTER COLUMN note TYPE TEXT;
