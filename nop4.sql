-- =======================================================
-- 1. LỆNH TẠO BẢNG NHẬT KÝ BIẾN ĐỘNG GIÁ
-- =======================================================
CREATE TABLE IF NOT EXISTS Price_Changes_Log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    medicine_id INT NOT NULL,
    old_price DECIMAL(15, 2) NOT NULL,
    new_price DECIMAL(15, 2) NOT NULL,
    status VARCHAR(20) NOT NULL,
    price_difference DECIMAL(15, 2) NOT NULL,
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- =======================================================
-- 2. LỆNH TẠO TRIGGER RÀO CHẮN VÀ GHI LOG TỰ ĐỘNG
-- =======================================================
DROP TRIGGER IF EXISTS TRG_Control_Medicine_Price;

DELIMITER //

CREATE TRIGGER TRG_Control_Medicine_Price
BEFORE UPDATE ON Medicines
FOR EACH ROW
BEGIN
    -- Kiểm tra điều kiện chặn: Giá mới phải lớn hơn 0
    IF NEW.price <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Lỗi: Giá thuốc mới không hợp lệ';
        
    -- Chỉ xử lý ghi nhật ký khi có sự thay đổi thực sự về giá tiền
    ELSEIF NEW.price <> OLD.price THEN
    
        -- Nhánh xử lý: TĂNG GIÁ
        IF NEW.price > OLD.price THEN
            INSERT INTO Price_Changes_Log (medicine_id, old_price, new_price, status, price_difference)
            VALUES (OLD.medicine_id, OLD.price, NEW.price, 'TĂNG GIÁ', (NEW.price - OLD.price));
            
        -- Nhánh xử lý: GIẢM GIÁ
        ELSEIF NEW.price < OLD.price THEN
            INSERT INTO Price_Changes_Log (medicine_id, old_price, new_price, status, price_difference)
            VALUES (OLD.medicine_id, OLD.price, NEW.price, 'GIẢM GIÁ', (OLD.price - NEW.price));
        END IF;
        
    END IF;
END //

DELIMITER ;

UPDATE Medicines 
SET price = 150000 
WHERE medicine_id = 1;

-- Kiểm tra kết quả trong bảng log (Sẽ có 1 dòng trạng thái 'TĂNG GIÁ')
SELECT * FROM Price_Changes_Log;

UPDATE Medicines 
SET price = 80000 
WHERE medicine_id = 2;

-- Kiểm tra kết quả trong bảng log (Sẽ có thêm 1 dòng trạng thái 'GIẢM GIÁ')
SELECT * FROM Price_Changes_Log;

UPDATE Medicines 
SET stock_quantity = 350 
WHERE medicine_id = 3;

-- Kiểm tra kết quả (Bảng log KHÔNG phát sinh bất kỳ bản ghi rác nào)
SELECT * FROM Price_Changes_Log;