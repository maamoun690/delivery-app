-- ============================================================
-- Schéma MySQL - App de livraison (client / livreur / partenaire / admin)
-- Montants en TND avec 3 décimales : DECIMAL(10,3)
-- ============================================================
CREATE DATABASE IF NOT EXISTS delivery_app CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE delivery_app;

-- ---------- 1. RÉGLAGES MODIFIABLES PAR L'ADMIN ----------
CREATE TABLE settings (
  `key` VARCHAR(80) PRIMARY KEY,
  `value` TEXT NOT NULL,
  description VARCHAR(255) NULL,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);
INSERT INTO settings (`key`, `value`, description) VALUES
 ('app_name', 'MonApp Delivery', 'Nom affiché dans l''app'),
 ('logo_url', '', 'Logo de l''app'),
 ('primary_color', '#C2571F', 'Couleur principale'),
 ('support_phone', '', 'Numéro du support'),
 ('delivery_fee_base', '3.000', 'Frais par retrait (<= seuil)'),
 ('delivery_fee_far', '5.000', 'Frais par retrait (> seuil)'),
 ('delivery_far_km', '3', 'Seuil de distance en km'),
 ('cashback_amount', '1.000', 'Cashback crédité après livraison'),
 ('cashback_min_order', '15.000', 'Commande minimum pour le cashback'),
 ('cashback_expiry_days', '30', 'Durée de validité du cashback'),
 ('points_per_tnd', '1', 'Points gagnés par TND dépensé'),
 ('points_per_tnd_value', '100', 'Nombre de points = 1 TND de remise'),
 ('maintenance_mode', '0', '1 = app en maintenance');

-- ---------- 2. UTILISATEURS ET RÔLES ----------
CREATE TABLE users (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(120) NOT NULL,
  phone VARCHAR(20) NOT NULL UNIQUE,
  email VARCHAR(160) NULL UNIQUE,
  password VARCHAR(255) NOT NULL,
  avatar_url VARCHAR(255) NULL,
  status ENUM('active','blocked') DEFAULT 'active',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE user_roles (
  user_id BIGINT UNSIGNED NOT NULL,
  role ENUM('client','courier','partner','admin') NOT NULL,
  PRIMARY KEY (user_id, role),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);
CREATE TABLE device_tokens (            -- notifications push (FCM)
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  token VARCHAR(255) NOT NULL UNIQUE,
  platform ENUM('android','ios') NOT NULL,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);
CREATE TABLE addresses (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  label VARCHAR(60) NULL,               -- Maison, Travail...
  address_text VARCHAR(255) NOT NULL,
  latitude DECIMAL(10,7) NOT NULL,
  longitude DECIMAL(10,7) NOT NULL,
  is_default TINYINT(1) DEFAULT 0,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ---------- 3. COMMERCES ET CATALOGUE ----------
CREATE TABLE store_types (              -- Restaurants, Supermarchés, Pâtisseries...
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(80) NOT NULL,
  image_url VARCHAR(255) NULL,
  sort_order INT DEFAULT 0,
  is_active TINYINT(1) DEFAULT 1
);
CREATE TABLE stores (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  store_type_id INT UNSIGNED NOT NULL,
  owner_user_id BIGINT UNSIGNED NULL,   -- compte partenaire
  name VARCHAR(140) NOT NULL,
  logo_url VARCHAR(255) NULL,
  cover_url VARCHAR(255) NULL,
  phone VARCHAR(20) NULL,
  address_text VARCHAR(255) NULL,
  latitude DECIMAL(10,7) NOT NULL,
  longitude DECIMAL(10,7) NOT NULL,
  prep_time_min INT DEFAULT 15,
  opens_at TIME NULL, closes_at TIME NULL,
  is_open TINYINT(1) DEFAULT 1,
  is_active TINYINT(1) DEFAULT 1,
  rating_avg DECIMAL(2,1) NULL,         -- NULL = "Nouveau"
  rating_count INT DEFAULT 0,
  FOREIGN KEY (store_type_id) REFERENCES store_types(id),
  FOREIGN KEY (owner_user_id) REFERENCES users(id) ON DELETE SET NULL
);
CREATE TABLE product_categories (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  store_id BIGINT UNSIGNED NOT NULL,
  name VARCHAR(100) NOT NULL,
  sort_order INT DEFAULT 0,
  FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE
);
CREATE TABLE products (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  store_id BIGINT UNSIGNED NOT NULL,
  category_id BIGINT UNSIGNED NULL,
  name VARCHAR(160) NOT NULL,
  description TEXT NULL,
  image_url VARCHAR(255) NULL,
  price DECIMAL(10,3) NOT NULL,
  discount_percent TINYINT UNSIGNED DEFAULT 0,   -- ex. -10%
  is_available TINYINT(1) DEFAULT 1,
  FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE,
  FOREIGN KEY (category_id) REFERENCES product_categories(id) ON DELETE SET NULL
);
CREATE TABLE option_groups (            -- "Choisissez votre makloub"
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  product_id BIGINT UNSIGNED NOT NULL,
  name VARCHAR(120) NOT NULL,
  min_select TINYINT DEFAULT 0,
  max_select TINYINT DEFAULT 1,
  FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE
);
CREATE TABLE options (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  group_id BIGINT UNSIGNED NOT NULL,
  name VARCHAR(120) NOT NULL,
  extra_price DECIMAL(10,3) DEFAULT 0,
  FOREIGN KEY (group_id) REFERENCES option_groups(id) ON DELETE CASCADE
);
CREATE TABLE favorites (
  user_id BIGINT UNSIGNED NOT NULL,
  store_id BIGINT UNSIGNED NULL,
  product_id BIGINT UNSIGNED NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ---------- 4. CONTENU DE L'ACCUEIL (ADMIN) ----------
CREATE TABLE banners (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  title VARCHAR(140) NULL,
  image_url VARCHAR(255) NOT NULL,
  link_store_id BIGINT UNSIGNED NULL,
  starts_at DATETIME NULL, ends_at DATETIME NULL,
  sort_order INT DEFAULT 0,
  is_active TINYINT(1) DEFAULT 1
);

-- ---------- 5. COUPONS ----------
CREATE TABLE coupons (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  code VARCHAR(40) NOT NULL UNIQUE,
  type ENUM('percent','fixed','free_delivery') NOT NULL,
  value DECIMAL(10,3) DEFAULT 0,
  min_order DECIMAL(10,3) DEFAULT 0,
  max_discount DECIMAL(10,3) NULL,
  starts_at DATETIME NULL, ends_at DATETIME NULL,
  max_uses INT NULL,
  max_uses_per_user INT DEFAULT 1,
  store_id BIGINT UNSIGNED NULL,        -- NULL = tous les commerces
  first_order_only TINYINT(1) DEFAULT 0,
  is_active TINYINT(1) DEFAULT 1,
  FOREIGN KEY (store_id) REFERENCES stores(id) ON DELETE CASCADE
);
CREATE TABLE coupon_usages (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  coupon_id BIGINT UNSIGNED NOT NULL,
  user_id BIGINT UNSIGNED NOT NULL,
  order_id BIGINT UNSIGNED NOT NULL,
  used_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (coupon_id) REFERENCES coupons(id),
  FOREIGN KEY (user_id) REFERENCES users(id)
);

-- ---------- 6. COMMANDES ----------
-- Une commande = 1 ou plusieurs retraits (pickups), frais calculés par retrait.
CREATE TABLE orders (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  address_id BIGINT UNSIGNED NOT NULL,
  courier_id BIGINT UNSIGNED NULL,
  status ENUM('pending','accepted','preparing','ready','picked_up','on_the_way','delivered','cancelled') DEFAULT 'pending',
  payment_method ENUM('cash','wallet','card') DEFAULT 'cash',
  note VARCHAR(255) NULL,
  subtotal DECIMAL(10,3) NOT NULL,
  store_discount DECIMAL(10,3) DEFAULT 0,
  coupon_code VARCHAR(40) NULL,
  coupon_discount DECIMAL(10,3) DEFAULT 0,
  points_used INT DEFAULT 0,
  points_discount DECIMAL(10,3) DEFAULT 0,
  wallet_used DECIMAL(10,3) DEFAULT 0,
  delivery_fee DECIMAL(10,3) NOT NULL,  -- figé à la validation
  total DECIMAL(10,3) NOT NULL,
  cancel_reason VARCHAR(255) NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  delivered_at TIMESTAMP NULL,
  FOREIGN KEY (user_id) REFERENCES users(id),
  FOREIGN KEY (address_id) REFERENCES addresses(id),
  FOREIGN KEY (courier_id) REFERENCES users(id)
);
CREATE TABLE order_pickups (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  order_id BIGINT UNSIGNED NOT NULL,
  store_id BIGINT UNSIGNED NOT NULL,
  distance_km DECIMAL(6,2) NOT NULL,
  delivery_fee DECIMAL(10,3) NOT NULL,
  FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE,
  FOREIGN KEY (store_id) REFERENCES stores(id)
);
CREATE TABLE order_items (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  pickup_id BIGINT UNSIGNED NOT NULL,
  product_id BIGINT UNSIGNED NOT NULL,
  product_name VARCHAR(160) NOT NULL,   -- copie du nom au moment de la commande
  unit_price DECIMAL(10,3) NOT NULL,
  quantity INT NOT NULL,
  options_text VARCHAR(255) NULL,       -- options choisies (copie)
  FOREIGN KEY (pickup_id) REFERENCES order_pickups(id) ON DELETE CASCADE
);
CREATE TABLE order_status_history (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  order_id BIGINT UNSIGNED NOT NULL,
  status VARCHAR(20) NOT NULL,
  changed_by BIGINT UNSIGNED NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE
);
CREATE TABLE reviews (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  order_id BIGINT UNSIGNED NOT NULL UNIQUE,
  user_id BIGINT UNSIGNED NOT NULL,
  store_id BIGINT UNSIGNED NOT NULL,
  store_rating TINYINT NOT NULL,
  courier_rating TINYINT NULL,
  comment VARCHAR(500) NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ---------- 7. LIVREURS ----------
CREATE TABLE courier_profiles (
  user_id BIGINT UNSIGNED PRIMARY KEY,
  vehicle ENUM('moto','velo','voiture') NOT NULL,
  validation_status ENUM('pending','approved','rejected') DEFAULT 'pending',
  is_online TINYINT(1) DEFAULT 0,
  current_lat DECIMAL(10,7) NULL,
  current_lng DECIMAL(10,7) NULL,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);
CREATE TABLE courier_locations (        -- historique GPS pendant une livraison
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  order_id BIGINT UNSIGNED NOT NULL,
  courier_id BIGINT UNSIGNED NOT NULL,
  latitude DECIMAL(10,7) NOT NULL,
  longitude DECIMAL(10,7) NOT NULL,
  recorded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX (order_id, recorded_at)
);

-- ---------- 8. PORTEFEUILLE (CASHBACK) ET FIDÉLITÉ ----------
CREATE TABLE wallet_transactions (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  amount DECIMAL(10,3) NOT NULL,        -- + crédit / - utilisation
  type ENUM('cashback','used','expired','admin_adjust') NOT NULL,
  order_id BIGINT UNSIGNED NULL,
  expires_at DATETIME NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id)
);
CREATE TABLE loyalty_transactions (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  points INT NOT NULL,                  -- + gain / - utilisation
  type ENUM('earned','used','expired','admin_adjust') NOT NULL,
  order_id BIGINT UNSIGNED NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id)
);

-- ---------- 9. CANDIDATURES ----------
CREATE TABLE courier_applications (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  vehicle VARCHAR(30) NOT NULL,
  documents_json JSON NULL,             -- liens vers CIN, permis, photo
  status ENUM('pending','approved','rejected') DEFAULT 'pending',
  admin_note VARCHAR(255) NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE partner_applications (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  business_name VARCHAR(140) NOT NULL,
  store_type_id INT UNSIGNED NULL,
  phone VARCHAR(20) NULL,
  address_text VARCHAR(255) NULL,
  status ENUM('pending','approved','rejected') DEFAULT 'pending',
  admin_note VARCHAR(255) NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ---------- 10. SUPPORT, CHAT ET NOTIFICATIONS ----------
CREATE TABLE support_tickets (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  order_id BIGINT UNSIGNED NULL,
  subject VARCHAR(160) NOT NULL,
  status ENUM('open','in_progress','closed') DEFAULT 'open',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE support_messages (         -- sert aussi au chat en direct
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  ticket_id BIGINT UNSIGNED NOT NULL,
  sender_id BIGINT UNSIGNED NOT NULL,
  message TEXT NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (ticket_id) REFERENCES support_tickets(id) ON DELETE CASCADE
);
CREATE TABLE notifications (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NULL,         -- NULL = envoi à tous (campagne admin)
  title VARCHAR(140) NOT NULL,
  body VARCHAR(255) NOT NULL,
  is_read TINYINT(1) DEFAULT 0,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ---------- 11. COLIS ENTRE PARTICULIERS ----------
CREATE TABLE parcels (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  courier_id BIGINT UNSIGNED NULL,
  pickup_address VARCHAR(255) NOT NULL, pickup_lat DECIMAL(10,7), pickup_lng DECIMAL(10,7),
  dropoff_address VARCHAR(255) NOT NULL, dropoff_lat DECIMAL(10,7), dropoff_lng DECIMAL(10,7),
  receiver_name VARCHAR(120) NOT NULL, receiver_phone VARCHAR(20) NOT NULL,
  description VARCHAR(255) NULL,
  delivery_fee DECIMAL(10,3) NOT NULL,
  status ENUM('pending','accepted','picked_up','on_the_way','delivered','cancelled') DEFAULT 'pending',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ---------- 12. JOURNAL DES ACTIONS ADMIN ----------
CREATE TABLE admin_logs (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  admin_id BIGINT UNSIGNED NOT NULL,
  action VARCHAR(120) NOT NULL,
  details JSON NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
