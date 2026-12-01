-- LOCAL DEVELOPMENT ONLY. Fictional master data for the screenshots in docs/screenshots/.
-- Run after you register the first account at /register.php; it attaches the rows
-- to the newest organization.

SET @org  = (SELECT MAX(id) FROM organizations);
SET @user = (SELECT created_by FROM organizations WHERE id = @org);

INSERT INTO warehouses (organization_id, name, is_default) VALUES
  (@org, 'Gudang Pabrik', 1),
  (@org, 'Gudang Showroom', 0);

INSERT INTO product_categories (organization_id, code, name) VALUES
  (@org, 'KRS', 'Kursi'), (@org, 'MJA', 'Meja'), (@org, 'SFA', 'Sofa');
SET @krs = (SELECT id FROM product_categories WHERE organization_id=@org AND code='KRS');
SET @mja = (SELECT id FROM product_categories WHERE organization_id=@org AND code='MJA');
SET @sfa = (SELECT id FROM product_categories WHERE organization_id=@org AND code='SFA');

INSERT INTO product_subcategories (organization_id, category_id, code, name) VALUES
  (@org, @krs, 'MKN', 'Kursi Makan'), (@org, @krs, 'LNG', 'Kursi Lounge'),
  (@org, @mja, 'MKN', 'Meja Makan'),  (@org, @mja, 'KPI', 'Meja Kopi'),
  (@org, @sfa, '2S', 'Sofa 2 Dudukan'), (@org, @sfa, '3S', 'Sofa 3 Dudukan');

INSERT INTO products (organization_id, name, category, category_id, subcategory_id, code, material, size, finishing, unit)
SELECT @org, p.name, c.name, c.id, s.id, p.code, p.material, p.size, p.finishing, 'pcs'
FROM (
  SELECT 'Kursi Makan Arka' name, 'KRS' cat, 'MKN' sub, 'KRS-MKN-001' code, 'Jati' material, '450x520x800' size, 'Natural Matte' finishing
  UNION ALL SELECT 'Kursi Makan Bima', 'KRS', 'MKN', 'KRS-MKN-002', 'Mahoni', '460x540x820', 'Walnut'
  UNION ALL SELECT 'Kursi Lounge Sora', 'KRS', 'LNG', 'KRS-LNG-001', 'Jati + Rotan', '720x780x760', 'Natural Matte'
  UNION ALL SELECT 'Meja Makan Laras 180', 'MJA', 'MKN', 'MJA-MKN-001', 'Jati', '1800x900x750', 'Natural Matte'
  UNION ALL SELECT 'Meja Kopi Tirta', 'MJA', 'KPI', 'MJA-KPI-001', 'Jati + Batu Teraso', '900x900x400', 'Dark Oak'
  UNION ALL SELECT 'Sofa Nara 2 Dudukan', 'SFA', '2S', 'SFA-2S-001', 'Rangka Jati, Fabric', '1600x850x780', 'Fabric Abu'
  UNION ALL SELECT 'Sofa Nara 3 Dudukan', 'SFA', '3S', 'SFA-3S-001', 'Rangka Jati, Fabric', '2100x850x780', 'Fabric Abu'
) p
JOIN product_categories c ON c.organization_id=@org AND c.code=p.cat
JOIN product_subcategories s ON s.category_id=c.id AND s.code=p.sub;

INSERT INTO contacts (organization_id, type, name, phone, address) VALUES
  (@org, 'customer', 'PT Contoh Interior', '021-0000000', 'Jl. Contoh No. 1, Jakarta'),
  (@org, 'customer', 'Hotel Contoh Bali', '0361-000000', 'Jl. Contoh No. 2, Badung'),
  (@org, 'vendor', 'CV Pengrajin Contoh', '0291-000000', 'Jepara');

INSERT INTO projects (organization_id, name, contact_id, created_by)
SELECT @org, 'Renovasi Lobby Hotel Contoh', id, @user FROM contacts WHERE organization_id=@org AND name='Hotel Contoh Bali';
INSERT INTO projects (organization_id, name, contact_id, created_by)
SELECT @org, 'Kantor PT Contoh Lt. 5', id, @user FROM contacts WHERE organization_id=@org AND name='PT Contoh Interior';
