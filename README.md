# Organ Donation and Transplantation Management System

## Project Overview
The Organ Donation and Transplantation Management System is a DBMS project designed to manage organ donation, patient registration, donor information, transplant requests, organ matching, and transplantation records.

## Technologies Used
- MySQL
- SQL

## Project Files

| File | Description |
|---|---|
| `DBMS_Phase3.sql` | Database creation, table definitions, constraints, triggers, sample data, and SQL queries. |
| `DBMS_Phase4.sql` | Stored procedures, functions, cursors, triggers, and testing queries. |

## Database Setup

Run the Phase 3 SQL script first to create the database structure and insert sample data.

**Important:** The Phase 3 script uses `organ_transplant_db`, while the Phase 4 script uses `organ_transplant_db_test`. They are not currently configured to run as one continuous setup. Check the database name and test data before running Phase 4.

## Requirements
- MySQL 8.0.16 or later.

## Note
The Phase 3 script contains DROP TABLE statements. Running it again can delete existing tables and their data in the target database. Use a test database and back up important data before execution.