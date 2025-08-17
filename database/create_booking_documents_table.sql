-- Migration script to create booking_documents table

CREATE TABLE IF NOT EXISTS booking_documents (
    id SERIAL PRIMARY KEY,
    booking_id VARCHAR(255) NOT NULL,
    document_url VARCHAR(255) NOT NULL,
    document_name VARCHAR(255) NOT NULL,
    uploaded_by VARCHAR(255) NOT NULL,
    uploaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE CASCADE
);
