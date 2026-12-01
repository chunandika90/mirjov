-- LOCAL DEVELOPMENT ONLY. Not a migration. Do not run on the server.
--
-- The SQL files in sql/ do not rebuild the database the current code expects.
-- This patch fills the gaps so the backoffice runs on a laptop. Every table and
-- column here was reconstructed from the INSERT/UPDATE/SELECT statements in the
-- PHP code. Types and lengths are guesses. The real structure lives only on the
-- production database; export it (phpMyAdmin > Export > Structure only) and turn
-- it into a proper migration in sql/.
--
-- Order:
--   1. sql/wujud-erp-schema-DEPLOY-READY.sql
--   2. sql/2026-07-31-user-tax-fields.sql
--   3. this file
--   4. sql/2026-09-04-manufaktur-approval-qc-tagihan.sql

SET FOREIGN_KEY_CHECKS=0;

-- Columns the code reads that the repo schema lacks
ALTER TABLE roles ADD COLUMN is_production_role TINYINT(1) NOT NULL DEFAULT 0;
ALTER TABLE user_organization_roles ADD COLUMN warehouse_id INT UNSIGNED NULL;
ALTER TABLE products
  ADD COLUMN barcode VARCHAR(100) NULL,
  ADD COLUMN description TEXT NULL,
  ADD COLUMN purchase_price DECIMAL(15,2) NULL,
  ADD COLUMN sale_price DECIMAL(15,2) NULL,
  ADD COLUMN category_id INT UNSIGNED NULL,
  ADD COLUMN subcategory_id INT UNSIGNED NULL,
  ADD COLUMN code VARCHAR(50) NULL;

-- Master Barang hierarchy and product history
CREATE TABLE product_categories (id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY, organization_id INT UNSIGNED NOT NULL, code VARCHAR(20) NULL, name VARCHAR(150) NOT NULL, created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP);
CREATE TABLE product_subcategories (id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY, organization_id INT UNSIGNED NOT NULL, category_id INT UNSIGNED NOT NULL, code VARCHAR(20) NULL, name VARCHAR(150) NOT NULL, created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP);
CREATE TABLE product_photos (id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY, product_id INT UNSIGNED NOT NULL, file_path VARCHAR(255) NOT NULL, sort_order INT NOT NULL DEFAULT 0, created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP);
CREATE TABLE product_audit_log (id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY, product_id INT UNSIGNED NOT NULL, changed_by INT UNSIGNED NULL, summary TEXT NULL, created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP);

-- Manufaktur module (no migration exists in the repo)
CREATE TABLE manufaktur_penawaran (id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY, organization_id INT UNSIGNED NOT NULL, doc_number VARCHAR(50) NOT NULL, po_number VARCHAR(100) NULL, dp_terms VARCHAR(255) NULL, tanggal DATE NULL, keterangan TEXT NULL, vendor_id INT UNSIGNED NULL, project_id INT UNSIGNED NULL, wording_pelunasan TEXT NULL, bank_name VARCHAR(100) NULL, bank_norek VARCHAR(50) NULL, bank_an VARCHAR(150) NULL, status VARCHAR(20) NOT NULL DEFAULT 'draft', created_by INT UNSIGNED NOT NULL, created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_by INT UNSIGNED NULL, updated_at DATETIME NULL, detail_updated_by INT UNSIGNED NULL, detail_updated_at DATETIME NULL, deleted_by INT UNSIGNED NULL, deleted_at DATETIME NULL);
CREATE TABLE manufaktur_penawaran_lines (id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY, manufaktur_penawaran_id INT UNSIGNED NOT NULL, product_id INT UNSIGNED NULL, product_name_snapshot VARCHAR(255) NULL, item_code VARCHAR(100) NULL, size_mm VARCHAR(100) NULL, finishing_id INT UNSIGNED NULL, finishing_snapshot VARCHAR(150) NULL, qty DECIMAL(15,2) NOT NULL DEFAULT 0, material_id INT UNSIGNED NULL, material_snapshot VARCHAR(150) NULL, material2_id INT UNSIGNED NULL, material2_snapshot VARCHAR(150) NULL, wood VARCHAR(150) NULL, texture_topcoat VARCHAR(150) NULL, deadline_mj DATE NULL, keterangan_mj TEXT NULL, timeline_pabrik VARCHAR(255) NULL, remark_pabrik TEXT NULL, updated_by_pabrik INT UNSIGNED NULL, updated_at_pabrik DATETIME NULL, update_transaction_no VARCHAR(100) NULL, created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP);
CREATE TABLE manufaktur_penawaran_line_attachments (id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY, line_id INT UNSIGNED NOT NULL, file_path VARCHAR(255) NOT NULL, original_name VARCHAR(255) NULL, uploaded_by INT UNSIGNED NULL, source VARCHAR(20) NULL, uploaded_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP);
CREATE TABLE manufaktur_penawaran_line_prices (id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY, line_id INT UNSIGNED NOT NULL, price_type VARCHAR(32) NOT NULL, price_value DECIMAL(15,2) NOT NULL DEFAULT 0, created_by INT UNSIGNED NULL, created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP);
CREATE TABLE manufaktur_po (id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY, organization_id INT UNSIGNED NOT NULL, doc_number VARCHAR(50) NOT NULL, po_number_vendor VARCHAR(100) NULL, tanggal DATE NULL, vendor_id INT UNSIGNED NULL, project_id INT UNSIGNED NULL, pemesan VARCHAR(150) NULL, waktu_produksi VARCHAR(100) NULL, keterangan TEXT NULL, status VARCHAR(20) NOT NULL DEFAULT 'draft', created_by INT UNSIGNED NOT NULL, created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_by INT UNSIGNED NULL, updated_at DATETIME NULL, deleted_by INT UNSIGNED NULL, deleted_at DATETIME NULL);
CREATE TABLE manufaktur_po_lines (id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY, manufaktur_po_id INT UNSIGNED NOT NULL, product_id INT UNSIGNED NULL, product_name_snapshot VARCHAR(255) NULL, series VARCHAR(150) NULL, size_mm VARCHAR(100) NULL, qty DECIMAL(15,2) NOT NULL DEFAULT 0, item_code VARCHAR(100) NULL, remarks TEXT NULL, created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP);
CREATE TABLE manufaktur_po_line_components (id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY, line_id INT UNSIGNED NOT NULL, component_name VARCHAR(150) NULL, pembuat VARCHAR(150) NULL, code VARCHAR(100) NULL, material VARCHAR(150) NULL, photo_path VARCHAR(255) NULL);
CREATE TABLE manufaktur_po_line_attachments (id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY, line_id INT UNSIGNED NOT NULL, file_path VARCHAR(255) NOT NULL, original_name VARCHAR(255) NULL, uploaded_by INT UNSIGNED NULL, source VARCHAR(20) NULL, uploaded_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP);
CREATE TABLE manufaktur_surat_jalan (id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY, organization_id INT UNSIGNED NOT NULL, doc_number VARCHAR(50) NOT NULL, tanggal DATE NULL, nomor_quotation VARCHAR(100) NULL, nomor_order_po VARCHAR(100) NULL, nomor_polisi VARCHAR(30) NULL, kepada_id INT UNSIGNED NULL, kepada_snapshot VARCHAR(255) NULL, tujuan_type VARCHAR(20) NOT NULL DEFAULT 'customer', tujuan_warehouse_id INT UNSIGNED NULL, warehouse_id INT UNSIGNED NULL, warehouse_snapshot VARCHAR(255) NULL, driver_name VARCHAR(150) NULL, keterangan TEXT NULL, status VARCHAR(20) NOT NULL DEFAULT 'draft', created_by INT UNSIGNED NOT NULL, created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_by INT UNSIGNED NULL, updated_at DATETIME NULL, deleted_by INT UNSIGNED NULL, deleted_at DATETIME NULL);
CREATE TABLE manufaktur_surat_jalan_lines (id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY, surat_jalan_id INT UNSIGNED NOT NULL, product_id INT UNSIGNED NULL, product_name_snapshot VARCHAR(255) NULL, item_code VARCHAR(100) NULL, qty DECIMAL(15,2) NOT NULL DEFAULT 0, kemasan VARCHAR(100) NULL, baik TINYINT(1) NULL, lengkap TINYINT(1) NULL, keterangan TEXT NULL, sort_order INT NOT NULL DEFAULT 0);
CREATE TABLE manufaktur_label (id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY, organization_id INT UNSIGNED NOT NULL, doc_number VARCHAR(50) NOT NULL, tanggal DATE NULL, created_by INT UNSIGNED NOT NULL, created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_by INT UNSIGNED NULL, updated_at DATETIME NULL, deleted_by INT UNSIGNED NULL, deleted_at DATETIME NULL);
CREATE TABLE manufaktur_label_lines (id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY, label_id INT UNSIGNED NOT NULL, product_id INT UNSIGNED NULL, product_name_snapshot VARCHAR(255) NULL, item_code VARCHAR(100) NULL, ukuran VARCHAR(100) NULL, koli VARCHAR(50) NULL, tujuan VARCHAR(255) NULL, pembuat VARCHAR(150) NULL, sort_order INT NOT NULL DEFAULT 0);
CREATE TABLE stock_opening_balance (id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY, organization_id INT UNSIGNED NOT NULL, doc_number VARCHAR(50) NOT NULL, tanggal DATE NULL, warehouse_id INT UNSIGNED NULL, keterangan TEXT NULL, created_by INT UNSIGNED NOT NULL, created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, deleted_by INT UNSIGNED NULL, deleted_at DATETIME NULL);
CREATE TABLE stock_opening_balance_lines (id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY, opening_balance_id INT UNSIGNED NOT NULL, product_id INT UNSIGNED NULL, product_name_snapshot VARCHAR(255) NULL, qty DECIMAL(15,2) NOT NULL DEFAULT 0, harga DECIMAL(15,2) NOT NULL DEFAULT 0, sort_order INT NOT NULL DEFAULT 0);

-- Soft-delete columns: almost every list query filters on deleted_at
ALTER TABLE contacts ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE delivery_orders ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE delivery_order_lines ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE goods_receipts ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE goods_receipt_lines ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE invoices ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE invoice_lines ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE kuitansi ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE materials ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE material_requests ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE material_request_lines ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE organizations ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE po_lines ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE products ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE product_collections ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE product_finishings ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE product_item_types ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE product_tiers ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE projects ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE purchase_orders ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE quotations ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE quotation_lines ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE roles ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE spk ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE spk_materials ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE stock_ledger ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE terms_conditions ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE users ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE warehouses ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE product_categories ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;
ALTER TABLE product_subcategories ADD COLUMN deleted_by INT UNSIGNED NULL, ADD COLUMN deleted_at DATETIME NULL;

SET FOREIGN_KEY_CHECKS=1;
