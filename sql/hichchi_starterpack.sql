CREATE TABLE IF NOT EXISTS `hichchi_starterpack_claims` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `claim_key` VARCHAR(100) NOT NULL,
    `citizenid` VARCHAR(50) NOT NULL,
    `license` VARCHAR(100) NOT NULL,
    `status` ENUM('processing', 'claimed') NOT NULL DEFAULT 'processing',
    `vehicle_id` INT UNSIGNED NULL DEFAULT NULL,
    `claimed_at` TIMESTAMP NULL DEFAULT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_hichchi_starterpack_claim_key` (`claim_key`),
    KEY `idx_hichchi_starterpack_citizenid` (`citizenid`),
    KEY `idx_hichchi_starterpack_license` (`license`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
