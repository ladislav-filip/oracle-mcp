-- Sample eshop data (insert only when products table is empty)
ALTER SESSION SET CONTAINER = XEPDB1;

DECLARE
  v_count NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_count FROM eshop.products;
  IF v_count > 0 THEN
    RETURN;
  END IF;

  INSERT INTO eshop.categories (name) VALUES ('Elektronika');
  INSERT INTO eshop.categories (name) VALUES ('Domacnost');
  INSERT INTO eshop.categories (name) VALUES ('Sport');

  INSERT INTO eshop.products (category_id, name, price, stock_qty) VALUES (1, 'Bezdratova sluchatka', 2499.00, 42);
  INSERT INTO eshop.products (category_id, name, price, stock_qty) VALUES (1, 'Mechanicka klavesnice', 3290.00, 18);
  INSERT INTO eshop.products (category_id, name, price, stock_qty) VALUES (1, 'USB-C hub', 890.00, 65);
  INSERT INTO eshop.products (category_id, name, price, stock_qty) VALUES (2, 'Kavovar', 4590.00, 12);
  INSERT INTO eshop.products (category_id, name, price, stock_qty) VALUES (2, 'Sada hrnku', 349.00, 120);
  INSERT INTO eshop.products (category_id, name, price, stock_qty) VALUES (3, 'Behaci boty', 2790.00, 30);
  INSERT INTO eshop.products (category_id, name, price, stock_qty) VALUES (3, 'Jogamatka', 699.00, 55);
  INSERT INTO eshop.products (category_id, name, price, stock_qty) VALUES (3, 'Lahvička na vodu', 199.00, 200);

  INSERT INTO eshop.customers (email, full_name) VALUES ('jana.novakova@example.cz', 'Jana Novakova');
  INSERT INTO eshop.customers (email, full_name) VALUES ('petr.svoboda@example.cz', 'Petr Svoboda');
  INSERT INTO eshop.customers (email, full_name) VALUES ('eva.dvorakova@example.cz', 'Eva Dvorakova');
  INSERT INTO eshop.customers (email, full_name) VALUES ('martin.horak@example.cz', 'Martin Horak');

  INSERT INTO eshop.orders (customer_id, status, total_amount) VALUES (1, 'completed', 5789.00);
  INSERT INTO eshop.orders (customer_id, status, total_amount) VALUES (2, 'pending', 2499.00);
  INSERT INTO eshop.orders (customer_id, status, total_amount) VALUES (3, 'shipped', 3489.00);
  INSERT INTO eshop.orders (customer_id, status, total_amount) VALUES (1, 'cancelled', 349.00);
  INSERT INTO eshop.orders (customer_id, status, total_amount) VALUES (4, 'completed', 2889.00);

  INSERT INTO eshop.order_items (order_id, product_id, quantity, unit_price) VALUES (1, 1, 1, 2499.00);
  INSERT INTO eshop.order_items (order_id, product_id, quantity, unit_price) VALUES (1, 4, 1, 3290.00);
  INSERT INTO eshop.order_items (order_id, product_id, quantity, unit_price) VALUES (2, 1, 1, 2499.00);
  INSERT INTO eshop.order_items (order_id, product_id, quantity, unit_price) VALUES (3, 6, 1, 2790.00);
  INSERT INTO eshop.order_items (order_id, product_id, quantity, unit_price) VALUES (3, 7, 1, 699.00);
  INSERT INTO eshop.order_items (order_id, product_id, quantity, unit_price) VALUES (4, 5, 1, 349.00);
  INSERT INTO eshop.order_items (order_id, product_id, quantity, unit_price) VALUES (5, 6, 1, 2790.00);
  INSERT INTO eshop.order_items (order_id, product_id, quantity, unit_price) VALUES (5, 8, 1, 99.00);

  COMMIT;
END;
/

EXIT;
