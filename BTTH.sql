-- Input: p_patient_id INT, p_product_id INT, p_quantity INT
-- Output: p_message VARCHAR(255)

-- Loại tham số dùng để trả thông báo
-- Sử dụng:OUT p_message VARCHAR(255)
-- Giải thích: Procedure cần trả kết quả xử lý ra ngoài cho Backend. OUT phù hợp để trả: thông báo thành công hay thông báo lỗi nghiệp vụ

-- Thiết kế luồng: Gạch đầu dòng các bước xử lý logic. Xác định các biến cục bộ cần khai báo và vị trí đặt các lệnh kiểm soát giao dịch.
-- B1: START TRANSACTION
-- B2: Lấy: tồn kho sản phẩm, đơn giá sản phẩm, số dư ví, trạng thái ví
-- B3: Kiểm tra ví có bị khóa không
-- B4: Kiểm tra tồn kho có đủ không
-- B5: Tính tổng tiền
-- B6: Kiểm tra số dư ví có đủ không
-- B7:Trừ tồn kho, Trừ tiền ví
-- B8: COMMIT
-- B9: Trả thông báo thành công

-- Phần B: Triển khai Code & Kiểm thử
-- Viết lệnh SQL tạo Procedure ProcessEquipmentPurchase theo thiết kế.
-- Viết 4 lệnh CALL để kiểm thử 4 kịch bản: (1) Mua hàng hợp lệ; (2) Lỗi Out of stock; (3) Lỗi Insufficient funds; (4) Lỗi Locked Account.

DELIMITER //

CREATE PROCEDURE ProcessEquipmentPurchase(
    IN p_patient_id INT,
    IN p_product_id INT,
    IN p_quantity INT,
    OUT p_message VARCHAR(255)
)
BEGIN

    DECLARE v_stock INT;
    DECLARE v_price DECIMAL(18,2);
    DECLARE v_balance DECIMAL(18,2);
    DECLARE v_wallet_status VARCHAR(20);
    DECLARE v_total_amount DECIMAL(18,2);

    -- Handler rollback nếu có lỗi SQL
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_message = 'That bai: Loi he thong';
    END;

    START TRANSACTION;
    -- Lấy thông tin sản phẩm
    SELECT stock, price INTO v_stock, v_price
    FROM Products
    WHERE product_id = p_product_id;

    -- Lấy thông tin ví
    SELECT balance, status INTO v_balance, v_wallet_status
    FROM Wallets
    WHERE patient_id = p_patient_id;

    -- Kiểm tra ví bị khóa
    IF v_wallet_status = 'Inactive' THEN
        ROLLBACK;
        SET p_message = 'That bai: Vi dang bi khoa';

    -- Kiểm tra tồn kho
    ELSEIF p_quantity > v_stock THEN
        ROLLBACK;
        SET p_message = 'That bai: Kho khong du san pham';

    ELSE

        -- Tính tổng tiền
        SET v_total_amount = p_quantity * v_price;

        -- Kiểm tra số dư ví
        IF v_total_amount > v_balance THEN
            ROLLBACK;
            SET p_message = 'That bai: So du vi khong du';

        ELSE
            -- Trừ tồn kho
            UPDATE Products
            SET stock = stock - p_quantity
            WHERE product_id = p_product_id;

            -- Trừ tiền ví
            UPDATE Wallets
            SET balance = balance - v_total_amount
            WHERE patient_id = p_patient_id;

            COMMIT;
            SET p_message = 'Thanh cong: Da xu ly don hang';
        END IF;
    END IF;
END //

DELIMITER ;

-- Kiểm thử
-- 1. Mua hàng hợp lệ
CALL ProcessEquipmentPurchase(1,2,1,@msg);
SELECT @msg;
-- Kết quả: Thanh cong: Da xu ly don hang

-- 2. Lỗi Out of stock
CALL ProcessEquipmentPurchase(1,1,100,@msg);
SELECT @msg;
-- Kết quả:That bai: Kho khong du san pham

-- 3. Lỗi Insufficient funds
-- Patient 2 chỉ có 50000.
CALL ProcessEquipmentPurchase(2,2,1,@msg);
SELECT @msg;
-- Kết quả: That bai: So du vi khong du

-- 4. Lỗi Locked Account
-- Patient 3 có ví Inactive.
CALL ProcessEquipmentPurchase(3,2,1,@msg);
SELECT @msg;
-- Kết quả:That bai: Vi dang bi khoa


