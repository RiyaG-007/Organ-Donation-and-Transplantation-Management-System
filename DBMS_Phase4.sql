
-- PHASE 4: ORGAN DONATION AND TRANSPLANTATION MANAGEMENT SYSTEM

USE organ_transplant_db_test;

-- Remove Phase 4 objects if this script is executed again
DROP PROCEDURE IF EXISTS GeneratePotentialMatches;
DROP PROCEDURE IF EXISTS GenerateMatchNotifications;

DROP FUNCTION IF EXISTS CountAvailableOrgans;
DROP FUNCTION IF EXISTS CountPatientMatches;

DROP TRIGGER IF EXISTS trg_update_organ_after_transplant;
DROP TRIGGER IF EXISTS trg_update_patient_after_transplant;


-- =====================================================
-- 1. STORED PROCEDURE 1
--    GeneratePotentialMatches
--    Includes CURSOR 1 and ERROR HANDLING
-- =====================================================

DELIMITER //

CREATE PROCEDURE GeneratePotentialMatches()
BEGIN
    DECLARE v_request_id INT;
    DECLARE v_done INT DEFAULT 0;

    -- Cursor 1: Fetch requests that can still be considered
    DECLARE request_cursor CURSOR FOR
        SELECT request_id
        FROM Transplant_Request
        WHERE request_status IN
        ('Pending', 'Under Review', 'Matched', 'Approved');

    -- Handles the end of cursor records
    DECLARE CONTINUE HANDLER FOR NOT FOUND
        SET v_done = 1;

    -- Handles SQL errors
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    OPEN request_cursor;

    request_loop: LOOP

        FETCH request_cursor INTO v_request_id;

        IF v_done = 1 THEN
            LEAVE request_loop;
        END IF;

        -- Find available organs with matching type and blood group
        INSERT INTO Organ_Match
        (
            organ_id,
            request_id,
            match_date,
            blood_group_match,
            match_status,
            doctor_remarks
        )
        SELECT
            o.organ_id,
            tr.request_id,
            CURRENT_DATE,
            TRUE,
            'Pending',
            'Basic compatibility identified. Awaiting doctor review.'
        FROM Transplant_Request tr
        JOIN Patient p
            ON tr.patient_id = p.patient_id
        JOIN Organ o
            ON tr.organ_type = o.organ_type
        WHERE tr.request_id = v_request_id
          AND p.waiting_status IN ('Waiting', 'Matched')
          AND o.organ_status = 'Available'
          AND o.blood_group = p.blood_group
          AND NOT EXISTS
          (
              SELECT 1
              FROM Organ_Match om
              WHERE om.organ_id = o.organ_id
                AND om.request_id = tr.request_id
          );

    END LOOP;

    CLOSE request_cursor;

    COMMIT;
END//


-- =====================================================
-- 2. STORED PROCEDURE 2
--    GenerateMatchNotifications
--    Includes CURSOR 2 and ERROR HANDLING
-- =====================================================

CREATE PROCEDURE GenerateMatchNotifications()
BEGIN
    DECLARE v_match_id INT;
    DECLARE v_patient_id INT;
    DECLARE v_done INT DEFAULT 0;

    -- Cursor 2: Fetch accepted matches not yet transplanted
    DECLARE match_cursor CURSOR FOR
        SELECT om.match_id, tr.patient_id
        FROM Organ_Match om
        JOIN Transplant_Request tr
            ON om.request_id = tr.request_id
        WHERE om.match_status = 'Accepted'
          AND NOT EXISTS
          (
              SELECT 1
              FROM Transplant t
              WHERE t.match_id = om.match_id
          );

    DECLARE CONTINUE HANDLER FOR NOT FOUND
        SET v_done = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    OPEN match_cursor;

    match_loop: LOOP

        FETCH match_cursor
        INTO v_match_id, v_patient_id;

        IF v_done = 1 THEN
            LEAVE match_loop;
        END IF;

        -- Avoid creating the same notification repeatedly
        IF NOT EXISTS
        (
            SELECT 1
            FROM Notification n
            WHERE n.patient_id = v_patient_id
              AND n.notification_type = 'Match Update'
              AND n.message = CONCAT(
                  'Match ',
                  v_match_id,
                  ' has been accepted and is awaiting transplant scheduling.'
              )
        )
        THEN

            INSERT INTO Notification
            (
                patient_id,
                hospital_id,
                doctor_id,
                notification_date,
                notification_type,
                message,
                recipient_type,
                notification_status
            )
            VALUES
            (
                v_patient_id,
                NULL,
                NULL,
                CURRENT_DATE,
                'Match Update',
                CONCAT(
                    'Match ',
                    v_match_id,
                    ' has been accepted and is awaiting transplant scheduling.'
                ),
                'Patient',
                'Pending'
            );

        END IF;

    END LOOP;

    CLOSE match_cursor;

    COMMIT;
END//


-- =====================================================
-- 3. FUNCTION 1
--    CountAvailableOrgans
-- =====================================================

CREATE FUNCTION CountAvailableOrgans
(
    p_organ_type VARCHAR(30),
    p_blood_group VARCHAR(3)
)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_count INT DEFAULT 0;

    SELECT COUNT(*)
    INTO v_count
    FROM Organ
    WHERE organ_type = p_organ_type
      AND blood_group = p_blood_group
      AND organ_status = 'Available';

    RETURN v_count;
END//


-- =====================================================
-- 4. FUNCTION 2
--    CountPatientMatches
-- =====================================================

CREATE FUNCTION CountPatientMatches
(
    p_patient_id INT
)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_count INT DEFAULT 0;

    SELECT COUNT(*)
    INTO v_count
    FROM Transplant_Request tr
    JOIN Organ_Match om
        ON tr.request_id = om.request_id
    WHERE tr.patient_id = p_patient_id
      AND om.match_status IN
          ('Pending', 'Accepted', 'Under Review')
      AND NOT EXISTS
      (
          SELECT 1
          FROM Transplant t
          WHERE t.match_id = om.match_id
      );

    RETURN v_count;
END//


-- =====================================================
-- 5. TRIGGER 1
--    Update Organ status after completed transplant
-- =====================================================

CREATE TRIGGER trg_update_organ_after_transplant
AFTER UPDATE ON Transplant
FOR EACH ROW
BEGIN
    IF NEW.transplant_status = 'Completed'
       AND OLD.transplant_status <> 'Completed' THEN

        UPDATE Organ
        SET organ_status = 'Transplanted'
        WHERE organ_id = NEW.organ_id;

    END IF;
END//


-- =====================================================
-- 6. TRIGGER 2
--    Update Patient status after completed transplant
-- =====================================================

CREATE TRIGGER trg_update_patient_after_transplant
AFTER UPDATE ON Transplant
FOR EACH ROW
BEGIN
    IF NEW.transplant_status = 'Completed'
       AND OLD.transplant_status <> 'Completed' THEN

        UPDATE Patient
        SET waiting_status = 'Transplanted'
        WHERE patient_id = NEW.patient_id;

    END IF;
END//

DELIMITER ;


-- =====================================================
-- 7. VERIFICATION
-- =====================================================

SHOW PROCEDURE STATUS
WHERE Db = 'organ_transplant_db_test';

SHOW FUNCTION STATUS
WHERE Db = 'organ_transplant_db_test';

SHOW TRIGGERS FROM organ_transplant_db_test;







USE organ_transplant_db_test;

-- 1. Check selected database
SELECT DATABASE();

-- 2. Test CountAvailableOrgans function
SELECT CountAvailableOrgans('Kidney', 'O+') AS Available_Kidneys;

-- 3. Test CountPatientMatches function
SELECT CountPatientMatches(1) AS Total_Patient_Matches;

-- 4. Check existing organs
SELECT * FROM Organ;

-- 5. Test GeneratePotentialMatches procedure
CALL GeneratePotentialMatches();
SELECT * FROM Organ_Match;

-- 6. Test GenerateMatchNotifications procedure
CALL GenerateMatchNotifications();
SELECT * FROM Notification;

-- 7. Check table structures before trigger testing
USE organ_transplant_db_test;

DESCRIBE Patient;
DESCRIBE Donor;
DESCRIBE Donation;
DESCRIBE Organ;
DESCRIBE Transplant_Request;

-- 8. Verify existing donor and donation values
SELECT DISTINCT donor_type, consent_status, donor_status
FROM Donor;

SELECT DISTINCT donation_type, consent_status, donation_status
FROM Donation;

-- 9. Check Transplant table structure
DESCRIBE Transplant;


-- 10. Create a test patient

USE organ_transplant_db_test;

INSERT INTO Patient
(
    hospital_id, full_name, date_of_birth, gender,
    blood_group, phone, email, address,
    registration_date, medical_condition,
    waiting_status, required_organ
)
VALUES
(
    1, 'Test Patient', '2000-05-15', 'F',
    'B+', '9000000001', 'test.patient@example.com',
    'Test Address', CURRENT_DATE, 'Test medical record',
    'Waiting', 'Kidney'
);

SET @test_patient_id = LAST_INSERT_ID();

SELECT * FROM Patient
WHERE patient_id = @test_patient_id;


-- 11. Create a test donor
INSERT INTO Donor
(
    hospital_id, full_name, date_of_birth, gender,
    blood_group, phone, email, address,
    donor_type, consent_status, registration_date, donor_status
)
VALUES
(
    1, 'Test Donor', '1980-06-10', 'M',
    'B+', '9000000002', 'test.donor@example.com',
    'Test Address', 'Living', 'Granted',
    CURRENT_DATE, 'Eligible'
);

SET @test_donor_id = LAST_INSERT_ID();

SELECT * FROM Donor
WHERE donor_id = @test_donor_id;


-- 12. Create a test donation
INSERT INTO Donation
(
    donor_id, hospital_id, donation_date,
    donation_type, consent_status, donation_status
)
VALUES
(
    @test_donor_id, 1, CURRENT_DATE,
    'Living', 'Granted', 'Completed'
);

SET @test_donation_id = LAST_INSERT_ID();

SELECT * FROM Donation
WHERE donation_id = @test_donation_id;


-- 13. Create a test organ
INSERT INTO Organ
(
    donation_id, organ_type, blood_group,
    organ_condition, availability_date,
    location, organ_status
)
VALUES
(
    @test_donation_id, 'Kidney', 'B+',
    'Suitable for testing', CURRENT_DATE,
    'Test Location', 'Available'
);

SET @test_organ_id = LAST_INSERT_ID();

SELECT * FROM Organ
WHERE organ_id = @test_organ_id;


-- 14. Create a test transplant request

INSERT INTO Transplant_Request
(
    patient_id, hospital_id, organ_type,
    request_date, urgency_level, request_status
)
VALUES
(
    @test_patient_id, 1, 'Kidney',
    CURRENT_DATE, 'Medium', 'Pending'
);

SET @test_request_id = LAST_INSERT_ID();

SELECT * FROM Transplant_Request
WHERE request_id = @test_request_id;


-- 15. Test GeneratePotentialMatches procedure

CALL GeneratePotentialMatches();

SELECT *
FROM Organ_Match
WHERE request_id = @test_request_id;


-- 16. Accept the test match

UPDATE Organ_Match
SET match_status = 'Accepted',
    doctor_remarks = 'Test match approved by doctor'
WHERE match_id = 3;

SELECT *
FROM Organ_Match
WHERE match_id = 3;


-- 17. Test GenerateMatchNotifications procedure
CALL GenerateMatchNotifications();

SELECT *
FROM Notification
WHERE patient_id = @test_patient_id;


-- 18. Create a scheduled test transplant
INSERT INTO Transplant
(
    match_id, patient_id, organ_id,
    hospital_id, doctor_id, transplant_date,
    transplant_status, outcome
)
VALUES
(
    3, 3, 3, 1, 1, CURRENT_DATE,
    'Scheduled', 'Test transplant'
);

SET @test_transplant_id = LAST_INSERT_ID();

SELECT *
FROM Transplant
WHERE transplant_id = @test_transplant_id;


-- 19. Complete the test transplant
UPDATE Transplant
SET transplant_status = 'Completed',
    outcome = 'Successful'
WHERE transplant_id = @test_transplant_id;

SELECT *
FROM Transplant
WHERE transplant_id = @test_transplant_id;


-- 20. Verify organ status update
SELECT organ_id, organ_status
FROM Organ
WHERE organ_id = @test_organ_id;



-- 21. Verify patient status update
SELECT patient_id, waiting_status
FROM Patient
WHERE patient_id = @test_patient_id;