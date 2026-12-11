-- V5__update_beverage_products.sql
-- Update VM001 slots 1, 2, 3 to Coca-Cola, Sting, and Pepsi (10,000 VND, 26 stock each)

UPDATE products
SET
    name = 'Coca-Cola Nguyên Bản 320ml',
    description = 'Nước ngọt có gas hương vị nguyên bản',
    image_url = '/images/products/cocacola.png',
    price_vnd = 10000,
    stock_quantity = 26,
    reserved_quantity = 0,
    is_active = true,
    updated_at = CURRENT_TIMESTAMP
WHERE id = '550e8400-e29b-41d4-a716-446655440001'
   OR (machine_id IN (SELECT id FROM machines WHERE machine_code = 'VM001') AND slot_number = 1);

UPDATE products
SET
    name = 'Sting Dâu Tây Đỏ 320ml',
    description = 'Nước tăng lực hương dâu sảng khoái',
    image_url = '/images/products/sting.png',
    price_vnd = 10000,
    stock_quantity = 26,
    reserved_quantity = 0,
    is_active = true,
    updated_at = CURRENT_TIMESTAMP
WHERE id = '550e8400-e29b-41d4-a716-446655440002'
   OR (machine_id IN (SELECT id FROM machines WHERE machine_code = 'VM001') AND slot_number = 2);

UPDATE products
SET
    name = 'Pepsi Nguyên Bản 320ml',
    description = 'Nước ngọt có gas mát lạnh sảng khoái',
    image_url = '/images/products/pepsi.png',
    price_vnd = 10000,
    stock_quantity = 26,
    reserved_quantity = 0,
    is_active = true,
    updated_at = CURRENT_TIMESTAMP
WHERE id = '550e8400-e29b-41d4-a716-446655440003'
   OR (machine_id IN (SELECT id FROM machines WHERE machine_code = 'VM001') AND slot_number = 3);
