DROP DATABASE IF EXISTS ArmyManagement;
CREATE DATABASE ArmyManagement;
USE ArmyManagement;

CREATE TABLE UNITS (
    unit_id INT PRIMARY KEY,
    unit_name VARCHAR(100) NOT NULL,
    location VARCHAR(100) NOT NULL,
    commander_name VARCHAR(100) NOT NULL
);

CREATE TABLE SOLDIERS (
    soldier_id INT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    rank_level VARCHAR(50),
    phone_number VARCHAR(20) UNIQUE,
    unit_id INT,
    birth_date DATE,
    
    CONSTRAINT fk_soldier_unit
        FOREIGN KEY (unit_id)
        REFERENCES UNITS(unit_id),

    CONSTRAINT chk_birth_date
        CHECK (birth_date < CURRENT_DATE)
);

CREATE TABLE MISSIONS (
    mission_id INT PRIMARY KEY,
    mission_name VARCHAR(100) NOT NULL,
    start_date DATE,
    budget DECIMAL(15,2),
    status ENUM('Planned', 'Ongoing', 'Completed'),
    CONSTRAINT chk_budget
        CHECK (budget > 0)
);

CREATE TABLE ASSIGNMENTS (
    assignment_id INT PRIMARY KEY,
    soldier_id INT,
    mission_id INT,
    role VARCHAR(100),
    assigned_date DATE DEFAULT (CURRENT_DATE),
	FOREIGN KEY (soldier_id) REFERENCES SOLDIERS(soldier_id),
	FOREIGN KEY (mission_id) REFERENCES MISSIONS(mission_id)
);

CREATE TABLE TRAINING_LOG (
    log_id INT PRIMARY KEY,
    soldier_id INT,
    activity_name VARCHAR(100),
    
    result_score DECIMAL(3,1) DEFAULT 5.0,

    log_date DATE,

    CONSTRAINT fk_training_soldier
        FOREIGN KEY (soldier_id)
        REFERENCES SOLDIERS(soldier_id),

    CONSTRAINT chk_result_score
        CHECK (result_score BETWEEN 0.0 AND 10.0)
);

INSERT INTO UNITS VALUES
(1, 'Sư đoàn Bộ binh 1', 'Hà Nội', 'Nguyễn Chí Thanh'),
(2, 'Lữ đoàn Đặc công 2', 'Nha Trang', 'Phạm Văn Trà'),
(3, 'Trung đoàn Pháo binh 3', 'Đà Nẵng', 'Trần Can'),
(4, 'Sư đoàn Không quân 4', 'Biên Hòa', 'Lê Trọng Tấn'),
(5, 'Bộ tư lệnh Vùng 5 Hải quân', 'Phú Quốc', 'Nguyễn Văn Hiến');

INSERT INTO SOLDIERS VALUES
(101, 'Nguyễn Văn Quyết', 'Thượng úy', '090111222', 1, '1995-05-15'),
(102, 'Trần Minh Chiến', 'Trung úy', '090333444', 1, '1998-11-20'),
(103, 'Lê Hồng Anh', 'Thiếu tá', '091555666', 2, '1985-02-10'),
(104, 'Phạm Đức Thắng', 'Thượng úy', '098777888', 3, '2001-07-25'),
(105, 'Hoàng Phi Hổ', 'Binh nhất', '097999000', 5, '2003-12-30');

INSERT INTO MISSIONS VALUES
(501, 'Chiến dịch Xanh', '2024-01-01', 600000000, 'Ongoing'),
(502, 'Cứu hộ bão lũ', '2024-05-10', 200000000, 'Completed'),
(503, 'Chiến dịch Biên giới', '2024-06-15', 1500000000, 'Planned'),
(504, 'Diễn tập thực địa', '2024-03-20', 450000000, 'Completed'),
(505, 'Tuần tra biển đảo', '2024-02-15', 800000000, 'Ongoing');

INSERT INTO ASSIGNMENTS VALUES
(1, 101, 501, 'Chỉ huy mũi nhọn', '2024-01-01'),
(2, 102, 501, 'Trinh sát', '2024-01-01'),
(3, 103, 502, 'Đội trưởng cứu hộ', '2024-05-10'),
(4, 104, 504, 'Pháo thủ', '2024-03-20'),
(5, 105, 505, 'Tuần tra viên', '2024-02-15');

-- 5. TRAINING_LOG
INSERT INTO TRAINING_LOG VALUES
(1, 101, 'Bắn súng AK47', 9.5, '2024-01-10'),
(2, 102, 'Chạy vũ trang 10km', 4.5, '2023-12-15'),
(3, 103, 'Chiến thuật đặc công', 8.0, '2024-02-20'),
(4, 104, 'Kỹ thuật pháo binh', 2.5, '2023-11-05'),
(5, 105, 'Bơi sinh tồn', 7.0, '2024-03-01');

-- 1. 
UPDATE MISSIONS
SET budget = budget * 1.15
WHERE status = 'Ongoing'
AND budget < 500000000;
-- 2.
DELETE FROM TRAINING_LOG
WHERE result_score < 3.0
AND YEAR(log_date) < 2024;
-- 3.
SELECT full_name, rank_level, unit_id
FROM SOLDIERS
WHERE rank_level = 'Thượng úy'
OR unit_id = 1;
-- 4.
SELECT *
FROM MISSIONS
WHERE budget BETWEEN 100000000 AND 500000000
AND mission_name LIKE 'Chiến dịch%';
-- 5.
SELECT *
FROM SOLDIERS
ORDER BY birth_date ASC
LIMIT 3 OFFSET 3;
-- 6.
SELECT 
    s.full_name,
    u.unit_name,
    m.mission_name,
    a.role
FROM ASSIGNMENTS a
JOIN SOLDIERS s
    ON a.soldier_id = s.soldier_id
JOIN UNITS u
    ON s.unit_id = u.unit_id
JOIN MISSIONS m
    ON a.mission_id = m.mission_id;
-- 7. 
SELECT 
    u.unit_name,
    SUM(m.budget) AS total_budget
FROM ASSIGNMENTS a
JOIN SOLDIERS s
    ON a.soldier_id = s.soldier_id
JOIN UNITS u
    ON s.unit_id = u.unit_id
JOIN MISSIONS m
    ON a.mission_id = m.mission_id
WHERE m.status = 'Completed'
GROUP BY u.unit_name
HAVING SUM(m.budget) > 1000000000;
-- 8.
SELECT 
    s.soldier_id,
    s.full_name,
    AVG(t.result_score) AS avg_score
FROM SOLDIERS s
JOIN TRAINING_LOG t
    ON s.soldier_id = t.soldier_id
GROUP BY s.soldier_id, s.full_name
HAVING avg_score = (
    SELECT MAX(avg_result)
    FROM (
        SELECT AVG(result_score) AS avg_result
        FROM TRAINING_LOG
        GROUP BY soldier_id
    ) AS temp
);
-- 9.
CREATE INDEX idx_fullname
ON SOLDIERS(full_name);

CREATE INDEX idx_ranklevel
ON SOLDIERS(rank_level);
-- 10.
CREATE VIEW vw_UnitSummary AS
SELECT u.unit_name, COUNT(DISTINCT s.soldier_id) AS total_soldiers, COUNT(DISTINCT a.mission_id) AS total_missions
FROM UNITS u
LEFT JOIN SOLDIERS s
    ON u.unit_id = s.unit_id
LEFT JOIN ASSIGNMENTS a
    ON s.soldier_id = a.soldier_id
GROUP BY u.unit_name;
-- 11.
DELIMITER //

CREATE TRIGGER trg_mission_completed
AFTER UPDATE ON MISSIONS
FOR EACH ROW
BEGIN
    IF NEW.status = 'Completed'
    AND OLD.status <> 'Completed' THEN
        INSERT INTO TRAINING_LOG
        (
            log_id,
            soldier_id,
            activity_name,
            result_score,
            log_date
        )
        SELECT
            (SELECT IFNULL(MAX(log_id),0) FROM TRAINING_LOG)
            + ROW_NUMBER() OVER(),
            a.soldier_id,
            'Mission Accomplished',
            10.0,
            CURDATE()
        FROM ASSIGNMENTS a
        WHERE a.mission_id = NEW.mission_id;
    END IF;
END //
DELIMITER ;
-- 12.
DELIMITER //
CREATE TRIGGER trg_default_rank
BEFORE INSERT ON SOLDIERS
FOR EACH ROW
BEGIN
    IF NEW.rank_level IS NULL
    OR NEW.rank_level = '' THEN
        SET NEW.rank_level = 'Binh nhì';
    END IF;
END //
DELIMITER ;
-- 13.
DELIMITER //

CREATE PROCEDURE sp_RankTraining(
    IN p_soldier_id INT
)
BEGIN
    DECLARE avg_score DECIMAL(4,2);
    
    SELECT AVG(result_score)
    INTO avg_score
    FROM TRAINING_LOG
    WHERE soldier_id = p_soldier_id;

    IF avg_score > 8.0 THEN
        SELECT 'Excellent' AS Result;
    ELSEIF avg_score >= 5.0 THEN
        SELECT 'Good' AS Result;
    ELSE
        SELECT 'Need Training' AS Result;
    END IF;
    
END //
DELIMITER ;

CALL sp_RankTraining(101);

-- 14. 
DELIMITER //

CREATE PROCEDURE sp_TransferSoldier(
    IN p_soldier_id INT,
    IN p_new_unit_id INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SELECT 'Transfer Failed' AS Message;
    END;

    START TRANSACTION;
    
    UPDATE SOLDIERS
    SET unit_id = p_new_unit_id
    WHERE soldier_id = p_soldier_id;

    INSERT INTO TRAINING_LOG
    (
        log_id,
        soldier_id,
        activity_name,
        result_score,
        log_date
    )
    VALUES
    (
        (SELECT IFNULL(MAX(log_id),0) + 1 FROM TRAINING_LOG),
        p_soldier_id,
        'Transferred to new unit',
        5.0,
        CURDATE()
    );
    COMMIT;

    SELECT 'Transfer Success' AS Message;

END //
DELIMITER ;

CALL sp_TransferSoldier(101, 2);