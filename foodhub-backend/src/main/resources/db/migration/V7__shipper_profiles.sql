-- Shipper applications: an account can take deliveries only after an admin approves its profile
CREATE TABLE shipper_profiles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
    status VARCHAR(30) NOT NULL DEFAULT 'PENDING'
        CHECK (status IN ('PENDING', 'APPROVED', 'REJECTED')),
    full_name VARCHAR(150) NOT NULL,
    phone VARCHAR(20) NOT NULL,
    identity_number VARCHAR(12) NOT NULL,
    area VARCHAR(200) NOT NULL,
    vehicle_type VARCHAR(30) NOT NULL CHECK (vehicle_type IN ('MOTORBIKE', 'ELECTRIC')),
    vehicle_name VARCHAR(100) NOT NULL,
    vehicle_color VARCHAR(50) NOT NULL,
    license_plate VARCHAR(20) NOT NULL,
    license_number VARCHAR(12),
    reject_reason TEXT,
    is_accepting BOOLEAN NOT NULL DEFAULT FALSE,
    reviewed_by UUID REFERENCES users(id) ON DELETE SET NULL,
    reviewed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- One person, one shipper account; a rejected application does not block the real owner of the number
CREATE UNIQUE INDEX uq_shipper_profiles_identity_number
    ON shipper_profiles (identity_number) WHERE status <> 'REJECTED';
CREATE INDEX idx_shipper_profiles_status ON shipper_profiles (status, created_at);

CREATE TABLE shipper_avatars (
    user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    content_type VARCHAR(50) NOT NULL,
    content BYTEA NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- When a delivery ended and why it failed: the shipper's history and earnings are read from these
ALTER TABLE deliveries ADD COLUMN finished_at TIMESTAMPTZ;
ALTER TABLE deliveries ADD COLUMN fail_reason TEXT;

UPDATE deliveries SET finished_at = delivered_at WHERE status = 'DELIVERED';
UPDATE deliveries d SET finished_at = o.cancelled_at, fail_reason = o.cancel_reason
    FROM orders o WHERE o.id = d.order_id AND d.status = 'CANCELLED';

CREATE INDEX idx_deliveries_shipper_finished ON deliveries (shipper_id, finished_at DESC);
CREATE INDEX idx_deliveries_waiting ON deliveries (created_at) WHERE status = 'WAITING_SHIPPER';
