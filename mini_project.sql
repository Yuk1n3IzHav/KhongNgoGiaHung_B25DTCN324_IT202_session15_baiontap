DROP DATABASE IF EXISTS SocialNetworkDB;
CREATE DATABASE SocialNetworkDB;
USE SocialNetworkDB;

CREATE TABLE users (
    user_id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE posts (
    post_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    content TEXT NOT NULL,

    like_count INT DEFAULT 0,
    comment_count INT DEFAULT 0,

    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_posts_users
        FOREIGN KEY (user_id)
        REFERENCES users(user_id)
);

CREATE TABLE comments (
    comment_id INT AUTO_INCREMENT PRIMARY KEY,

    post_id INT NOT NULL,
    user_id INT NOT NULL,

    content TEXT NOT NULL,

    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_comments_posts
        FOREIGN KEY (post_id)
        REFERENCES posts(post_id)
        ON DELETE CASCADE,

    CONSTRAINT fk_comments_users
        FOREIGN KEY (user_id)
        REFERENCES users(user_id)
);

CREATE TABLE friends (
    friendship_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    friend_id INT NOT NULL,
    status VARCHAR(20) NOT NULL CHECK (status IN ('pending', 'accepted')),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_not_self_friend CHECK (user_id <> friend_id),
	FOREIGN KEY (user_id) REFERENCES users(user_id),
	FOREIGN KEY (friend_id) REFERENCES users(user_id),
    CONSTRAINT uq_friend_pair
        UNIQUE (
            (LEAST(user_id, friend_id)),
            (GREATEST(user_id, friend_id))
        )
);

CREATE TABLE post_logs (
    log_id INT AUTO_INCREMENT PRIMARY KEY,

    post_id INT,
    deleted_by INT,

    deleted_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    note VARCHAR(255)

);

CREATE FULLTEXT INDEX idx_post_content ON posts(content);

-- 1. Đăng ký thành viên

DELIMITER //

CREATE PROCEDURE sp_register_user(
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN p_email VARCHAR(100)
)
BEGIN

    DECLARE v_count INT;

    SELECT COUNT(*)
    INTO v_count
    FROM users
    WHERE username = p_username;

    IF v_count > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Username đã tồn tại';
    END IF;

    SELECT COUNT(*)
    INTO v_count
    FROM users
    WHERE email = p_email;

    IF v_count > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Email đã tồn tại';
    END IF;

    INSERT INTO users(username, password, email)
    VALUES (
        p_username,
        SHA2(p_password, 256),
        p_email
    );

END //

DELIMITER ;



-- 2. Đăng bài viết

DELIMITER //

CREATE PROCEDURE sp_create_post(
    IN p_user_id INT,
    IN p_content TEXT
)
BEGIN

    INSERT INTO posts(user_id, content)
    VALUES (p_user_id, p_content);

END //

DELIMITER ;



-- 3. Thích / Hủy thích bài viết

DELIMITER //

CREATE TRIGGER trg_after_like_insert
AFTER INSERT ON likes
FOR EACH ROW
BEGIN

    UPDATE posts
    SET like_count = like_count + 1
    WHERE post_id = NEW.post_id;

END //

DELIMITER ;


DELIMITER //

CREATE TRIGGER trg_after_like_delete
AFTER DELETE ON likes
FOR EACH ROW
BEGIN

    UPDATE posts
    SET like_count = like_count - 1
    WHERE post_id = OLD.post_id;

END //

DELIMITER ;



-- 4. Gửi lời mời kết bạn

DELIMITER //

CREATE PROCEDURE sp_send_friend_request(
    IN p_user_id INT,
    IN p_friend_id INT
)
BEGIN

    DECLARE v_count INT;

    IF p_user_id = p_friend_id THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Không thể tự kết bạn';
    END IF;

    SELECT COUNT(*)
    INTO v_count
    FROM friends
    WHERE LEAST(user_id, friend_id)
        = LEAST(p_user_id, p_friend_id)
    AND GREATEST(user_id, friend_id)
        = GREATEST(p_user_id, p_friend_id);

    IF v_count > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Quan hệ bạn bè đã tồn tại';
    END IF;

    INSERT INTO friends(user_id, friend_id, status)
    VALUES (
        p_user_id,
        p_friend_id,
        'pending'
    );

END //

DELIMITER ;



-- 5. Chấp nhận / Hủy kết bạn

DELIMITER //

CREATE PROCEDURE sp_accept_friend_request(
    IN p_friendship_id INT
)
BEGIN

    UPDATE friends
    SET status = 'accepted'
    WHERE friendship_id = p_friendship_id;

END //

DELIMITER ;


DELIMITER //

CREATE PROCEDURE sp_remove_friend(
    IN p_friendship_id INT
)
BEGIN

    DELETE FROM friends
    WHERE friendship_id = p_friendship_id;

END //

DELIMITER ;



-- 6. Xem thông tin người dùng

CREATE VIEW view_user_profile AS
SELECT
    u.user_id,
    u.username,
    u.email,
    u.created_at,

    COUNT(DISTINCT p.post_id) AS total_posts,

    COUNT(DISTINCT f.friendship_id) AS total_friends

FROM users u

LEFT JOIN posts p
    ON u.user_id = p.user_id

LEFT JOIN friends f
    ON (
        (u.user_id = f.user_id
        OR u.user_id = f.friend_id)
        AND f.status = 'accepted'
    )

GROUP BY
    u.user_id,
    u.username,
    u.email,
    u.created_at;



-- 7. Xem bài viết theo từ khóa

CREATE FULLTEXT INDEX idx_post_content
ON posts(content);


DELIMITER //

CREATE PROCEDURE sp_search_posts(
    IN p_keyword VARCHAR(100)
)
BEGIN

    SELECT
        post_id,
        user_id,
        content,
        like_count,
        comment_count,
        created_at
    FROM posts
    WHERE MATCH(content)
    AGAINST(p_keyword IN NATURAL LANGUAGE MODE);

END //

DELIMITER ;



-- 8. Báo cáo hoạt động

CREATE VIEW view_user_activity AS
SELECT
    u.user_id,
    u.username,

    COUNT(DISTINCT p.post_id) AS total_posts,

    COALESCE(SUM(p.like_count), 0) AS total_likes,

    COALESCE(SUM(p.comment_count), 0) AS total_comments

FROM users u

LEFT JOIN posts p
    ON u.user_id = p.user_id

GROUP BY
    u.user_id,
    u.username;



-- 9. Gợi ý kết bạn

DELIMITER //

CREATE PROCEDURE sp_friend_suggestions(
    IN p_user_id INT
)
BEGIN

    WITH accepted_friends AS (

        SELECT
            CASE
                WHEN user_id = p_user_id
                    THEN friend_id
                ELSE user_id
            END AS friend_user_id

        FROM friends

        WHERE status = 'accepted'
        AND (
            user_id = p_user_id
            OR friend_id = p_user_id
        )
    )

    SELECT DISTINCT
        u.user_id,
        u.username

    FROM friends f

    JOIN users u
        ON (
            u.user_id = f.user_id
            OR u.user_id = f.friend_id
        )

    WHERE (
        f.user_id IN (
            SELECT friend_user_id
            FROM accepted_friends
        )

        OR

        f.friend_id IN (
            SELECT friend_user_id
            FROM accepted_friends
        )
    )

    AND u.user_id <> p_user_id

    AND u.user_id NOT IN (
        SELECT friend_user_id
        FROM accepted_friends
    );

END //

DELIMITER ;



-- 10. Quản lý xóa bài viết

DELIMITER //

CREATE PROCEDURE sp_delete_post(
    IN p_post_id INT,
    IN p_user_id INT
)
BEGIN

    DECLARE v_exists INT;

    START TRANSACTION;

    SELECT COUNT(*)
    INTO v_exists
    FROM posts
    WHERE post_id = p_post_id
    AND user_id = p_user_id;

    IF v_exists = 0 THEN

        ROLLBACK;

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Không có quyền xóa bài viết';

    END IF;

    DELETE FROM posts
    WHERE post_id = p_post_id;

    COMMIT;

END //

DELIMITER ;



-- 11. Quản lý xóa tài khoản

DELIMITER //

CREATE PROCEDURE sp_delete_user(
    IN p_user_id INT
)
BEGIN

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
    END;

    START TRANSACTION;

    DELETE FROM likes
    WHERE user_id = p_user_id;

    DELETE FROM comments
    WHERE user_id = p_user_id;

    DELETE FROM friends
    WHERE user_id = p_user_id
       OR friend_id = p_user_id;

    DELETE FROM posts
    WHERE user_id = p_user_id;

    DELETE FROM users
    WHERE user_id = p_user_id;

    COMMIT;

END //

DELIMITER ;