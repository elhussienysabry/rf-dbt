
-- CUSTOMERS
INSERT INTO raw.customers VALUES
(1, 'Ahmed Mohamed', 'ahmed@mail.com', 'Egypt', '2026-01-10 09:00:00'),
(2, 'Sara Ali', 'sara@mail.com', 'Egypt', '2026-01-12 10:30:00'),
(3, 'Omar Hassan', 'omar@mail.com', 'Saudi Arabia', '2026-01-15 12:00:00'),
(4, 'Mona Adel', NULL, 'Egypt', '2026-01-18 14:00:00'),
(5, '  Youssef Khaled  ', 'youssef@mail.com', 'Egypt', '2026-01-20 16:00:00'),
(6, 'Nour Ibrahim', 'NOUR@MAIL.COM', 'UAE', '2026-01-22 11:00:00');

-- PRODUCTS
INSERT INTO raw.products VALUES
(101, 'Laptop', 'Electronics', 25000.00),
(102, 'Wireless Mouse', 'Accessories', 500.00),
(103, 'Mechanical Keyboard', 'Accessories', 1200.00),
(104, 'Monitor', 'Electronics', 7500.00),
(105, 'USB-C Hub', 'Accessories', 900.00);

-- ORDERS
INSERT INTO raw.orders VALUES
(1001, 1, '2026-02-01 10:00:00', 'delivered'),
(1002, 2, '2026-02-02 12:30:00', 'delivered'),
(1003, 1, '2026-02-03 15:00:00', 'pending'),
(1004, 3, '2026-02-04 09:30:00', 'delivered'),
(1005, 4, '2026-02-05 13:00:00', 'cancelled'),
(1006, 5, '2026-02-06 17:00:00', 'delivered'),
(1007, 6, '2026-02-07 11:00:00', 'shipped');

-- ORDER ITEMS
INSERT INTO raw.order_items VALUES
(1, 1001, 101, 1, 25000.00),
(2, 1001, 102, 2, 500.00),
(3, 1002, 103, 1, 1200.00),
(4, 1002, 105, 2, 900.00),
(5, 1003, 104, 1, 7500.00),
(6, 1004, 101, 1, 25000.00),
(7, 1004, 103, 1, 1200.00),
(8, 1005, 102, 1, 500.00),
(9, 1006, 104, 2, 7500.00),
(10, 1007, 105, 3, 900.00);

-- PAYMENTS
INSERT INTO raw.payments VALUES
(5001, 1001, 'credit_card', 26000.00, 'paid'),
(5002, 1002, 'cash', 3000.00, 'paid'),
(5003, 1003, 'credit_card', 7500.00, 'pending'),
(5004, 1004, 'bank_transfer', 26200.00, 'paid'),
(5005, 1005, 'credit_card', 500.00, 'refunded'),
(5006, 1006, 'cash', 15000.00, 'paid'),
(5007, 1007, 'credit_card', 2700.00, 'pending');
