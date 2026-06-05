-- Tạo schema
CREATE SCHEMA ss9_bai8;
-- Tạo bảng Customers
-- drop table ss9_bai8.customers;
CREATE TABLE ss9_bai8.customers (
                                    customer_id serial PRIMARY KEY,
                                    name VARCHAR(100) NOT NULL,
                                    total_spent NUMERIC(12,2) NOT NULL DEFAULT 0,
                                    CONSTRAINT chk_total_spent
                                        CHECK (total_spent >= 0)
);

-- Tạo bảng Orders
CREATE TABLE ss9_bai8.orders (
                                 order_id serial PRIMARY KEY,
                                 customer_id INT references ss9_bai8.customers(customer_id),
                                 total_amount NUMERIC(12,2) NOT NULL,
                                 CONSTRAINT chk_total_amount
                                     CHECK (total_amount > 0)


);
INSERT INTO ss9_bai8.customers(name, total_spent)
SELECT
    'Customer ' || i,
    0
FROM generate_series(1,100) AS i;
INSERT INTO ss9_bai8.orders(customer_id, total_amount)
SELECT
    (RANDOM() * 99 + 1)::INT,
    ROUND((100 + RANDOM() * 4900)::NUMERIC, 2)
FROM generate_series(1,100);

--cập nhật total_spent
UPDATE ss9_bai8.customers c
SET total_spent = (
    SELECT COALESCE(SUM(o.total_amount), 0)
    FROM ss9_bai8.orders o
    WHERE o.customer_id = c.customer_id
);

-- Tạo Procedure add_order_and_update_customer(p_customer_id INT, p_amount NUMERIC) để:
-- Thêm đơn hàng mới vào bảng Orders
-- Cập nhật total_spent trong bảng Customers
-- Sử dụng biến và xử lý điều kiện để đảm bảo khách hàng tồn tại
-- Sử dụng EXCEPTION để báo lỗi nếu thêm đơn hàng thất bại
-- Gọi Procedure với tham số mẫu và kiểm tra kết quả trên cả hai bảng
create or replace procedure add_order_and_update_customer(p_customer_id INT, p_amount NUMERIC)
language plpgsql
as
    $$
begin
        --kiểm tra người dùng có tồn tại không
        if not exists(select 1 from ss9_bai8.orders where customer_id = p_customer_id) then
            raise exception 'Người dùng không tồn tại';
end if;

        --kiểm tra điều kiện và thêm vào bảng order,cập nhật total_spent bảng customers
        if p_amount > 0 then
            insert into ss9_bai8.orders(customer_id,total_amount)
            values (p_customer_id,p_amount);
update ss9_bai8.customers
set total_spent = total_spent + p_amount
where customers.customer_id = p_customer_id;
end if;
        raise notice 'Thêm đơn hàng thành công';

        --bắt lỗi ngoại lệ
exception
    when others then
        raise exception 'Lỗi xảy ra: %',SQLERRM;
end;
    $$;

--gọi procedure
call add_order_and_update_customer(56,10000);--thêm vào đơn hàng của khách hàng có id=56 với giá đơn hàng là 10000
select * from ss9_bai8.customers where customer_id = 56;--gọi bảng customers với id = 56 để xem đã cập nhật được total_spent chưa
select * from ss9_bai8.orders where customer_id = 56;--gọi để xem đơn hàng đã được thêm mới vào chưa
