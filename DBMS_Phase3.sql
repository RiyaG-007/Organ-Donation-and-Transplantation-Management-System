-- PHASE 3: ORGAN DONATION AND TRANSPLANTATION MANAGEMENT SYSTEM
-- MySQL 8.0.16+ (CHECK constraints are enforced from 8.0.16)
CREATE DATABASE IF NOT EXISTS organ_transplant_db;
USE organ_transplant_db;

DROP TRIGGER IF EXISTS trg_transplant_match_bi;
DROP TRIGGER IF EXISTS trg_transplant_match_bu;
DROP TRIGGER IF EXISTS trg_match_status_bu;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS Snapshot_Link; -- remove the obsolete helper from the earlier draft
DROP TABLE IF EXISTS Notification;
DROP TABLE IF EXISTS Transplant;
DROP TABLE IF EXISTS Organ_Match;
DROP TABLE IF EXISTS Medical_Examination;
DROP TABLE IF EXISTS Transplant_Request;
DROP TABLE IF EXISTS Organ;
DROP TABLE IF EXISTS Donation;
DROP TABLE IF EXISTS Donor;
DROP TABLE IF EXISTS Patient;
DROP TABLE IF EXISTS Doctor;
DROP TABLE IF EXISTS Hospital;
SET FOREIGN_KEY_CHECKS = 1;

CREATE TABLE Hospital (
    hospital_id INT AUTO_INCREMENT PRIMARY KEY,
    hospital_name VARCHAR(150) NOT NULL,
    registration_number VARCHAR(50) NOT NULL UNIQUE,
    phone VARCHAR(20) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    address VARCHAR(255) NOT NULL,
    city VARCHAR(60) NOT NULL,
    state VARCHAR(60) NOT NULL,
    country VARCHAR(60) NOT NULL,
    hospital_status VARCHAR(30) NOT NULL DEFAULT 'Active',
    CHECK (hospital_status IN ('Active','Inactive','Suspended'))
) ENGINE=InnoDB;

CREATE TABLE Doctor (
    doctor_id INT AUTO_INCREMENT PRIMARY KEY,
    doctor_name VARCHAR(100) NOT NULL,
    specialization VARCHAR(80) NOT NULL,
    license_number VARCHAR(30) NOT NULL UNIQUE,
    phone VARCHAR(20) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    doctor_status VARCHAR(30) NOT NULL DEFAULT 'Active',
    CHECK (doctor_status IN ('Active','Inactive','Suspended'))
) ENGINE=InnoDB;

CREATE TABLE Patient (
    patient_id INT AUTO_INCREMENT PRIMARY KEY,
    hospital_id INT NOT NULL,
    full_name VARCHAR(100) NOT NULL,
    date_of_birth DATE NOT NULL,
    gender CHAR(1) NOT NULL,
    blood_group VARCHAR(3) NOT NULL,
    phone VARCHAR(20) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    address VARCHAR(255),
    registration_date DATE NOT NULL,
    medical_condition VARCHAR(255),
    waiting_status VARCHAR(30) NOT NULL DEFAULT 'Waiting',
    required_organ VARCHAR(30) NOT NULL,
    CONSTRAINT fk_patient_hospital FOREIGN KEY (hospital_id)
        REFERENCES Hospital(hospital_id),
    CHECK (gender IN ('M','F','O')),
    CHECK (blood_group IN ('A+','A-','B+','B-','AB+','AB-','O+','O-')),
    CHECK (waiting_status IN ('Waiting','Matched','Transplanted','Inactive'))
) ENGINE=InnoDB;

CREATE TABLE Donor (
    donor_id INT AUTO_INCREMENT PRIMARY KEY,
    hospital_id INT NOT NULL,
    full_name VARCHAR(100) NOT NULL,
    date_of_birth DATE NOT NULL,
    gender CHAR(1) NOT NULL,
    blood_group VARCHAR(3) NOT NULL,
    phone VARCHAR(20) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    address VARCHAR(255),
    donor_type VARCHAR(20) NOT NULL,
    consent_status VARCHAR(20) NOT NULL,
    registration_date DATE NOT NULL,
    donor_status VARCHAR(30) NOT NULL DEFAULT 'Registered',
    CONSTRAINT fk_donor_hospital FOREIGN KEY (hospital_id)
        REFERENCES Hospital(hospital_id),
    CHECK (gender IN ('M','F','O')),
    CHECK (blood_group IN ('A+','A-','B+','B-','AB+','AB-','O+','O-')),
    CHECK (donor_type IN ('Living','Deceased')),
    CHECK (consent_status IN ('Granted','Pending','Withdrawn','Not Granted')),
    CHECK (donor_status IN ('Registered','Eligible','Ineligible','Inactive'))
) ENGINE=InnoDB;

CREATE TABLE Donation (
    donation_id INT AUTO_INCREMENT PRIMARY KEY,
    donor_id INT NOT NULL,
    hospital_id INT NOT NULL,
    donation_date DATE NOT NULL,
    donation_type VARCHAR(20) NOT NULL,
    consent_status VARCHAR(20) NOT NULL,
    donation_status VARCHAR(30) NOT NULL,
    CONSTRAINT fk_donation_donor FOREIGN KEY (donor_id)
        REFERENCES Donor(donor_id),
    CONSTRAINT fk_donation_hospital FOREIGN KEY (hospital_id)
        REFERENCES Hospital(hospital_id),
    CHECK (donation_type IN ('Living','Deceased')),
    CHECK (consent_status IN ('Granted','Pending','Withdrawn','Not Granted')),
    CHECK (donation_status IN ('Recorded','Approved','Rejected','Completed'))
) ENGINE=InnoDB;

CREATE TABLE Organ (
    organ_id INT AUTO_INCREMENT PRIMARY KEY,
    donation_id INT NOT NULL,
    organ_type VARCHAR(30) NOT NULL,
    blood_group VARCHAR(3) NOT NULL,
    organ_condition VARCHAR(255) NOT NULL,
    availability_date DATE NOT NULL,
    location VARCHAR(150),
    organ_status VARCHAR(30) NOT NULL DEFAULT 'Available',
    CONSTRAINT fk_organ_donation FOREIGN KEY (donation_id)
        REFERENCES Donation(donation_id),
    CHECK (blood_group IN ('A+','A-','B+','B-','AB+','AB-','O+','O-')),
    CHECK (organ_status IN ('Available','Reserved','Transplanted','Unavailable'))
) ENGINE=InnoDB;

CREATE TABLE Transplant_Request (
    request_id INT AUTO_INCREMENT PRIMARY KEY,
    patient_id INT NOT NULL,
    hospital_id INT NOT NULL,
    organ_type VARCHAR(30) NOT NULL,
    request_date DATE NOT NULL,
    urgency_level VARCHAR(20) NOT NULL,
    request_status VARCHAR(30) NOT NULL DEFAULT 'Pending',
    CONSTRAINT fk_request_patient FOREIGN KEY (patient_id)
        REFERENCES Patient(patient_id),
    CONSTRAINT fk_request_hospital FOREIGN KEY (hospital_id)
        REFERENCES Hospital(hospital_id),
    CHECK (urgency_level IN ('Low','Medium','High','Critical')),
    CHECK (request_status IN ('Pending','Under Review','Matched','Approved','Rejected','Completed'))
) ENGINE=InnoDB;

CREATE TABLE Medical_Examination (
    examination_id INT AUTO_INCREMENT PRIMARY KEY,
    examination_date DATE NOT NULL,
    blood_group VARCHAR(3) NOT NULL,
    medical_condition VARCHAR(255),
    test_result TEXT,
    doctor_id INT NOT NULL,
    patient_id INT NULL,
    donor_id INT NULL,
    examination_status VARCHAR(30) NOT NULL,
    CONSTRAINT fk_exam_doctor FOREIGN KEY (doctor_id)
        REFERENCES Doctor(doctor_id),
    CONSTRAINT fk_exam_patient FOREIGN KEY (patient_id)
        REFERENCES Patient(patient_id),
    CONSTRAINT fk_exam_donor FOREIGN KEY (donor_id)
        REFERENCES Donor(donor_id),
    CHECK (blood_group IN ('A+','A-','B+','B-','AB+','AB-','O+','O-')),
    CHECK ((patient_id IS NOT NULL AND donor_id IS NULL)
        OR (patient_id IS NULL AND donor_id IS NOT NULL))
) ENGINE=InnoDB;

CREATE TABLE Organ_Match (
    match_id INT AUTO_INCREMENT PRIMARY KEY,
    organ_id INT NOT NULL,
    request_id INT NOT NULL,
    match_date DATE NOT NULL,
    blood_group_match BOOLEAN NOT NULL,
    match_status VARCHAR(30) NOT NULL,
    doctor_remarks TEXT,
    CONSTRAINT uq_organ_request UNIQUE (organ_id, request_id),
    CONSTRAINT uq_match_organ UNIQUE (match_id, organ_id),
    CONSTRAINT fk_match_organ FOREIGN KEY (organ_id)
        REFERENCES Organ(organ_id),
    CONSTRAINT fk_match_request FOREIGN KEY (request_id)
        REFERENCES Transplant_Request(request_id),
    CHECK (match_status IN ('Pending','Accepted','Rejected','Under Review'))
) ENGINE=InnoDB;

-- Optional one-to-one participation: each Transplant has one Match and one Organ;
-- UNIQUE NOT NULL prevents a Match or Organ from being used by more than one Transplant,
-- but does not require every Match or Organ to have a Transplant.
CREATE TABLE Transplant (
    transplant_id INT AUTO_INCREMENT PRIMARY KEY,
    match_id INT NOT NULL UNIQUE,
    patient_id INT NOT NULL,
    organ_id INT NOT NULL UNIQUE,
    hospital_id INT NOT NULL,
    doctor_id INT NOT NULL,
    transplant_date DATE NOT NULL,
    transplant_status VARCHAR(30) NOT NULL,
    outcome VARCHAR(255),
    CONSTRAINT fk_transplant_match FOREIGN KEY (match_id)
        REFERENCES Organ_Match(match_id),
    CONSTRAINT fk_transplant_match_organ FOREIGN KEY (match_id, organ_id)
        REFERENCES Organ_Match(match_id, organ_id),
    CONSTRAINT fk_transplant_patient FOREIGN KEY (patient_id)
        REFERENCES Patient(patient_id),
    CONSTRAINT fk_transplant_organ FOREIGN KEY (organ_id)
        REFERENCES Organ(organ_id),
    CONSTRAINT fk_transplant_hospital FOREIGN KEY (hospital_id)
        REFERENCES Hospital(hospital_id),
    CONSTRAINT fk_transplant_doctor FOREIGN KEY (doctor_id)
        REFERENCES Doctor(doctor_id),
    CHECK (transplant_status IN ('Scheduled','In Progress','Completed','Cancelled'))
) ENGINE=InnoDB;


-- Phase 2 R11: only an accepted Match may result in a Transplant.
-- The Patient on Transplant and the Patient on the linked Request remain
-- separate references because Phase 2 does not state that their IDs must be equal.
DELIMITER //
CREATE TRIGGER trg_transplant_match_bi
BEFORE INSERT ON Transplant
FOR EACH ROW
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM Organ_Match om
        WHERE om.match_id = NEW.match_id
          AND om.organ_id = NEW.organ_id
          AND om.match_status = 'Accepted'
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Transplant must reference an Accepted Match and its Organ';
    END IF;
END//

CREATE TRIGGER trg_transplant_match_bu
BEFORE UPDATE ON Transplant
FOR EACH ROW
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM Organ_Match om
        WHERE om.match_id = NEW.match_id
          AND om.organ_id = NEW.organ_id
          AND om.match_status = 'Accepted'
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Transplant must reference an Accepted Match and its Organ';
    END IF;
END//

CREATE TRIGGER trg_match_status_bu
BEFORE UPDATE ON Organ_Match
FOR EACH ROW
BEGIN
    IF EXISTS (
        SELECT 1
        FROM Transplant t
        WHERE t.match_id = OLD.match_id
          AND (NEW.match_status <> 'Accepted' OR NEW.organ_id <> OLD.organ_id)
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'A Match linked to a Transplant must remain Accepted with the same Organ';
    END IF;
END//
DELIMITER ;

CREATE TABLE Notification (
    notification_id INT AUTO_INCREMENT PRIMARY KEY,
    patient_id INT NULL,
    hospital_id INT NULL,
    doctor_id INT NULL,
    notification_date DATE NOT NULL,
    notification_type VARCHAR(50) NOT NULL,
    message VARCHAR(500) NOT NULL,
    recipient_type VARCHAR(20) NOT NULL,
    notification_status VARCHAR(30) NOT NULL DEFAULT 'Pending',
    CONSTRAINT fk_notification_patient FOREIGN KEY (patient_id)
        REFERENCES Patient(patient_id),
    CONSTRAINT fk_notification_hospital FOREIGN KEY (hospital_id)
        REFERENCES Hospital(hospital_id),
    CONSTRAINT fk_notification_doctor FOREIGN KEY (doctor_id)
        REFERENCES Doctor(doctor_id),
    CHECK (
        (recipient_type = 'Patient' AND patient_id IS NOT NULL
            AND hospital_id IS NULL AND doctor_id IS NULL)
        OR
        (recipient_type = 'Hospital' AND patient_id IS NULL
            AND hospital_id IS NOT NULL AND doctor_id IS NULL)
        OR
        (recipient_type = 'Doctor' AND patient_id IS NULL
            AND hospital_id IS NULL AND doctor_id IS NOT NULL)
    ),
    CHECK (notification_status IN ('Pending','Delivered','Failed'))
) ENGINE=InnoDB;

-- Role-specific FKs are stored in their own entity tables; the universal relation in the report
-- uses distinct role-prefixed aliases (e.g. request_hospital_id vs transplant_hospital_id).
-- Phase 3 uniqueness assumptions: Hospital.registration_number and email,
-- Doctor.license_number and email, and Patient.email and Donor.email are UNIQUE NOT NULL.
-- These are additional candidate-key assumptions, not newly named entities.

-- SAMPLE DATA
INSERT INTO Hospital
(hospital_id,hospital_name,registration_number,phone,email,address,city,state,country,hospital_status)
VALUES
(1,'City Transplant Centre','HT-1001','011-40001001','contact@citytransplant.example',
 '12 Health Avenue','New Delhi','Delhi','India','Active'),
(2,'Green Valley Hospital','HT-1002','0124-40001002','info@greenvalley.example',
 '45 Care Road','Gurugram','Haryana','India','Active');

INSERT INTO Doctor
(doctor_id,doctor_name,specialization,license_number,phone,email,doctor_status)
VALUES
(1,'Dr. Asha Mehta','Transplant Surgery','MED-77881','9876500001','asha.mehta@example','Active'),
(2,'Dr. Kabir Rao','Nephrology','MED-77882','9876500002','kabir.rao@example','Active');

INSERT INTO Patient
(patient_id,hospital_id,full_name,date_of_birth,gender,blood_group,phone,email,address,
 registration_date,medical_condition,waiting_status,required_organ)
VALUES
(1,1,'Ananya Sharma','1998-04-12','F','O+','9876511001','ananya@example','Delhi',
 '2026-01-15','Chronic kidney disease','Transplanted','Kidney'),
(2,2,'Arjun Verma','1989-09-20','M','A+','9876511002','arjun@example','Gurugram',
 '2026-01-16','Liver disease','Transplanted','Liver');

INSERT INTO Donor
(donor_id,hospital_id,full_name,date_of_birth,gender,blood_group,phone,email,address,
 donor_type,consent_status,registration_date,donor_status)
VALUES
(1,1,'Rahul Sharma','1975-02-10','M','O+','9876522001','rahul@example','Delhi',
 'Deceased','Granted','2026-01-10','Eligible'),
(2,2,'Neha Kapoor','1995-07-18','F','A+','9876522002','neha@example','Gurugram',
 'Living','Granted','2026-01-12','Eligible');

INSERT INTO Donation
(donation_id,donor_id,hospital_id,donation_date,donation_type,consent_status,donation_status)
VALUES
(1,1,1,'2026-02-01','Deceased','Granted','Completed'),
(2,2,2,'2026-02-05','Living','Granted','Completed');

INSERT INTO Organ
(organ_id,donation_id,organ_type,blood_group,organ_condition,availability_date,location,organ_status)
VALUES
(1,1,'Kidney','O+','Suitable after clinical assessment','2026-02-02','City Transplant Centre','Transplanted'),
(2,2,'Liver','A+','Suitable after clinical assessment','2026-02-06','Green Valley Hospital','Transplanted');

INSERT INTO Transplant_Request
(request_id,patient_id,hospital_id,organ_type,request_date,urgency_level,request_status)
VALUES
(1,1,1,'Kidney','2026-02-03','High','Completed'),
(2,2,2,'Liver','2026-02-07','Critical','Completed');

INSERT INTO Medical_Examination
(examination_id,examination_date,blood_group,medical_condition,test_result,doctor_id,patient_id,donor_id,examination_status)
VALUES
(1,'2026-02-08','O+','Stable for review','Pre-transplant assessment recorded',1,1,NULL,'Completed'),
(2,'2026-02-09','O+','Donor assessment recorded','Donor screening recorded',2,NULL,1,'Completed');

INSERT INTO Organ_Match
(match_id,organ_id,request_id,match_date,blood_group_match,match_status,doctor_remarks)
VALUES
(1,1,1,'2026-02-10',TRUE,'Accepted','Basic blood group compatibility recorded; clinical approval required.'),
(2,2,2,'2026-02-11',TRUE,'Accepted','Basic blood group compatibility recorded; clinical approval required.');

INSERT INTO Transplant
(transplant_id,match_id,patient_id,organ_id,hospital_id,doctor_id,transplant_date,transplant_status,outcome)
VALUES
(1,1,1,1,1,1,'2026-02-15','Completed','Post-operative monitoring recorded.'),
(2,2,2,2,2,2,'2026-02-18','Completed','Post-operative monitoring recorded.');

INSERT INTO Notification
(notification_id,patient_id,hospital_id,doctor_id,notification_date,notification_type,message,recipient_type,notification_status)
VALUES
(1,1,NULL,NULL,'2026-02-10','Match Alert','A potential organ match has been accepted for review.','Patient','Delivered'),
(2,NULL,NULL,1,'2026-02-11','Procedure Update','Transplant procedure has been scheduled.','Doctor','Pending');

-- VERIFICATION QUERIES
SHOW TABLES;
DESCRIBE Patient;
DESCRIBE Medical_Examination;
DESCRIBE Organ_Match;
DESCRIBE Transplant;
DESCRIBE Notification;

-- Q1. Potential matches: Patient, Request, Match and Organ
SELECT p.patient_id, p.full_name, r.request_id, o.organ_id, o.organ_type,
       m.match_id, m.match_status, m.match_date
FROM Patient p
JOIN Transplant_Request r ON r.patient_id = p.patient_id
JOIN Organ_Match m ON m.request_id = r.request_id
JOIN Organ o ON o.organ_id = m.organ_id
ORDER BY m.match_id;

-- Q2. Transplant details with Patient, Organ, Hospital and Doctor
SELECT t.transplant_id, p.full_name AS patient_name, o.organ_type,
       h.hospital_name, d.doctor_name, t.transplant_date,
       t.transplant_status, t.outcome
FROM Transplant t
JOIN Patient p ON p.patient_id = t.patient_id
JOIN Organ o ON o.organ_id = t.organ_id
JOIN Hospital h ON h.hospital_id = t.hospital_id
JOIN Doctor d ON d.doctor_id = t.doctor_id
ORDER BY t.transplant_id;

-- Q3. Donation details with Donor and managing Hospital
SELECT dn.donation_id, dr.full_name AS donor_name, h.hospital_name,
       dn.donation_date, dn.donation_type, dn.donation_status
FROM Donation dn
JOIN Donor dr ON dr.donor_id = dn.donor_id
JOIN Hospital h ON h.hospital_id = dn.hospital_id
ORDER BY dn.donation_id;

-- Q4. Medical examinations with the applicable Patient or Donor
SELECT me.examination_id, me.examination_date, me.blood_group,
       p.full_name AS patient_name, dnr.full_name AS donor_name,
       doc.doctor_name, me.examination_status
FROM Medical_Examination me
JOIN Doctor doc ON doc.doctor_id = me.doctor_id
LEFT JOIN Patient p ON p.patient_id = me.patient_id
LEFT JOIN Donor dnr ON dnr.donor_id = me.donor_id
ORDER BY me.examination_id;

-- Q5. Notifications with the selected recipient
SELECT n.notification_id, n.notification_type, n.recipient_type,
       COALESCE(p.full_name, h.hospital_name, d.doctor_name) AS recipient_name,
       n.notification_status
FROM Notification n
LEFT JOIN Patient p ON p.patient_id = n.patient_id
LEFT JOIN Hospital h ON h.hospital_id = n.hospital_id
LEFT JOIN Doctor d ON d.doctor_id = n.doctor_id
ORDER BY n.notification_id;

-- Row count verification: all eleven Phase 2 relations have sample records.
SELECT 'Hospital' AS TableName, COUNT(*) AS TotalRows FROM Hospital
UNION ALL SELECT 'Doctor', COUNT(*) FROM Doctor
UNION ALL SELECT 'Patient', COUNT(*) FROM Patient
UNION ALL SELECT 'Donor', COUNT(*) FROM Donor
UNION ALL SELECT 'Donation', COUNT(*) FROM Donation
UNION ALL SELECT 'Organ', COUNT(*) FROM Organ
UNION ALL SELECT 'Transplant_Request', COUNT(*) FROM Transplant_Request
UNION ALL SELECT 'Medical_Examination', COUNT(*) FROM Medical_Examination
UNION ALL SELECT 'Organ_Match', COUNT(*) FROM Organ_Match
UNION ALL SELECT 'Transplant', COUNT(*) FROM Transplant
UNION ALL SELECT 'Notification', COUNT(*) FROM Notification;

-- Foreign-key and uniqueness checks (run separately; expected to fail):
-- INSERT INTO Patient
-- (patient_id, hospital_id, full_name, date_of_birth, gender, blood_group,
--  phone, email, registration_date, waiting_status, required_organ)
-- VALUES
-- (99, 999, 'Invalid Patient', '2000-01-01', 'M', 'O+',
--  '9000000000', 'invalid99@example', '2026-03-01', 'Waiting', 'Kidney');
-- Expected result: FK violation because hospital_id 999 does not exist.
--
-- INSERT INTO Organ_Match(match_id,organ_id,request_id,match_date,blood_group_match,match_status)
-- VALUES (99,1,1,'2026-02-12',TRUE,'Pending'); -- UNIQUE violation: (organ_id,request_id) exists.
--
-- INSERT INTO Medical_Examination(examination_id,examination_date,blood_group,
-- doctor_id,patient_id,donor_id,examination_status)
-- VALUES (99,'2026-03-01','O+',1,1,1,'Completed'); -- CHECK violation: both subjects set.



-- Expected trigger failure: changing an accepted Match used by a Transplant to Rejected.
-- Run separately; do not include in the successful setup batch.
-- UPDATE Organ_Match SET match_status = 'Rejected' WHERE match_id = 1;
-- Expected result: trigger rejects the update because a linked Transplant exists.


