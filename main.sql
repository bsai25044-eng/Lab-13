-- MedievalKingdom Database Schema
-- Run this file to create all tables, triggers, and initial structure.
-- PowerShell import command (run from the project folder):
--   mysql -u root -p -e "source main.sql" MedievalKingdom
-- Or from inside the MySQL prompt:
--   SOURCE C:/path/to/Lab-13/main.sql;

CREATE DATABASE IF NOT EXISTS MedievalKingdom;
USE MedievalKingdom;

-- ==================================================== PEOPLE ====================================================

CREATE TABLE IF NOT EXISTS People
(
    person_id   INT PRIMARY KEY AUTO_INCREMENT,

    first_name  VARCHAR(255) NOT NULL,
    last_name   VARCHAR(255),                   -- can be unknown

    dob         DATE NOT NULL,

    gender      CHAR NOT NULL
                    CHECK(gender IN ('M', 'F')),

    religion    VARCHAR(255),                   -- can be NULL e.g. Atheist

    father_id   INT,                            -- can be unknown

    lord_id     INT,                            -- except king, all other people have a lord
                                                -- FK added in ALTER TABLE due to circular reference

    social_class VARCHAR(255) DEFAULT 'Commoner'
                    CHECK(social_class IN ('Commoner', 'Noble', 'Royal', 'Crown', 'Slave', 'Peasant')),

    FOREIGN KEY (father_id) REFERENCES People(person_id)
        ON DELETE SET NULL
        ON UPDATE CASCADE
);

-- ==================================================== LORDS ====================================================

CREATE TABLE IF NOT EXISTS Lords
(
    lord_id         INT PRIMARY KEY AUTO_INCREMENT,

    title           VARCHAR(255) NOT NULL,

    person_id       INT NOT NULL UNIQUE,        -- UNIQUE: one person only has one noble title

    rank_           VARCHAR(255) NOT NULL
                        CHECK(rank_ IN ('Duke', 'Crown', 'Prince', 'Earl', 'Viscount', 'Marquess', 'Baron', 'Baronet', 'Knight')),

    is_hereditary   BOOLEAN DEFAULT FALSE NOT NULL,

    manors_owned    INT DEFAULT 0,

    FOREIGN KEY (person_id) REFERENCES People(person_id)
        ON UPDATE CASCADE
);

-- ==================================================== ALTER PEOPLE (circular FK) ====================================================

ALTER TABLE People
ADD CONSTRAINT fk_lord_ppl
    FOREIGN KEY (lord_id) REFERENCES Lords(lord_id)
    ON UPDATE CASCADE;

-- ==================================================== TRIGGER: Crown must have NULL lord_id ====================================================

DROP TRIGGER IF EXISTS chk_king_null_lord;

DELIMITER $$

CREATE TRIGGER chk_king_null_lord
BEFORE INSERT ON People
FOR EACH ROW
BEGIN
    IF (NEW.social_class != 'Crown' AND NEW.lord_id IS NULL) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Only Crown can have NULL lord_id. Non-Crown must come under a lord.';
    ELSEIF (NEW.social_class = 'Crown' AND NEW.lord_id IS NOT NULL) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Crown does not come under any lord. lord_id must be NULL.';
    END IF;
END$$

DELIMITER ;

-- ==================================================== CROPS ====================================================

CREATE TABLE IF NOT EXISTS Crops
(
    crop_id             INT PRIMARY KEY AUTO_INCREMENT,
    crop_name           VARCHAR(255) NOT NULL,
    farthings_per_bushel INT NOT NULL
                            CHECK(farthings_per_bushel > 0)
);

-- ==================================================== REGIONS ====================================================

CREATE TABLE IF NOT EXISTS Regions
(
    region_id       INT PRIMARY KEY AUTO_INCREMENT,

    region_name     VARCHAR(255) NOT NULL UNIQUE,

    lord_id         INT NOT NULL,

    region_type     VARCHAR(255) NOT NULL
                        CHECK(region_type IN ('Duchy', 'County', 'Province', 'March', 'Barony', 'Viscounty')),

    area_in_acres   DECIMAL(10, 2) NOT NULL
                        CHECK(area_in_acres > 0),

    FOREIGN KEY (lord_id) REFERENCES Lords(lord_id)
        ON UPDATE CASCADE
);

-- ==================================================== LANDS ====================================================

CREATE TABLE IF NOT EXISTS Lands
(
    land_id         INT PRIMARY KEY AUTO_INCREMENT,
    owner_id        INT NOT NULL,
    fertility_level INT DEFAULT 0
                        CHECK(fertility_level >= 0 AND fertility_level <= 5),
    region_id       INT NOT NULL,
    area_in_acres   DECIMAL(10, 2) NOT NULL
                        CHECK(area_in_acres > 0),

    FOREIGN KEY (owner_id) REFERENCES People(person_id)
        ON UPDATE CASCADE
);

-- ==================================================== ALTER LANDS (region FK added after Regions table exists) ====================================================

ALTER TABLE Lands
ADD CONSTRAINT fk_region_id
    FOREIGN KEY (region_id) REFERENCES Regions(region_id)
    ON UPDATE CASCADE;

-- ==================================================== TAX PAYMENTS ====================================================

CREATE TABLE IF NOT EXISTS TaxPayments
(
    region_id           INT,
    year                INT,
    tax_collected       BIGINT DEFAULT 0 NOT NULL
                            CHECK(tax_collected >= 0),
    tax_paid_to_crown   BIGINT DEFAULT 0 NOT NULL
                            CHECK(tax_paid_to_crown >= 0),

    FOREIGN KEY (region_id) REFERENCES Regions(region_id),

    PRIMARY KEY(region_id, year)
);

-- ==================================================== PRODUCTION (Crops x Lands bridge table) ====================================================

CREATE TABLE IF NOT EXISTS Production
(
    crop_id             INT,
    land_id             INT,
    year                INT,
    acres_planted       DECIMAL(10, 2) NOT NULL
                            CHECK(acres_planted >= 0),
    crop_qtt_bushels    DECIMAL(10, 2) NOT NULL
                            CHECK(crop_qtt_bushels >= 0),

    PRIMARY KEY (crop_id, land_id, year),

    FOREIGN KEY (crop_id) REFERENCES Crops(crop_id)
        ON UPDATE CASCADE,

    FOREIGN KEY (land_id) REFERENCES Lands(land_id)
        ON UPDATE CASCADE
);

-- ==================================================== SHOPS ====================================================

CREATE TABLE IF NOT EXISTS Shops
(
    shop_id                 INT PRIMARY KEY AUTO_INCREMENT,
    shop_name               VARCHAR(255) NOT NULL,
    owner_id                INT NOT NULL,
    region_id               INT NOT NULL,
    annual_avg_farthings    BIGINT DEFAULT 0
                                CHECK(annual_avg_farthings >= 0),
    year_established        INT,

    FOREIGN KEY (owner_id) REFERENCES People(person_id)
        ON UPDATE CASCADE,

    FOREIGN KEY (region_id) REFERENCES Regions(region_id)
        ON UPDATE CASCADE
);

-- ==================================================== OBLIGATIONS ====================================================

CREATE TABLE IF NOT EXISTS Obligations
(
    obligation_id   INT PRIMARY KEY AUTO_INCREMENT,
    obligor_id      INT NOT NULL,
    obligee_id      INT NOT NULL,
    description     VARCHAR(255) NOT NULL,
    date_fulfilled  DATE,

    FOREIGN KEY (obligor_id) REFERENCES People(person_id)
        ON UPDATE CASCADE,

    FOREIGN KEY (obligee_id) REFERENCES People(person_id)
        ON UPDATE CASCADE
);

DROP TRIGGER IF EXISTS chk_not_self_oblg;

DELIMITER $$

CREATE TRIGGER chk_not_self_oblg
BEFORE INSERT ON Obligations
FOR EACH ROW
BEGIN
    IF (NEW.obligor_id = NEW.obligee_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cannot owe yourself!';
    END IF;
END$$

DELIMITER ;

-- ==================================================== GRANTS ====================================================

CREATE TABLE IF NOT EXISTS Grants
(
    grant_id        INT PRIMARY KEY AUTO_INCREMENT,
    granter_id      INT NOT NULL,
    grantee_id      INT NOT NULL,
    grant_          VARCHAR(255) NOT NULL,
    amount          BIGINT NOT NULL,
    date_granted    DATE NOT NULL,

    FOREIGN KEY (granter_id) REFERENCES People(person_id)
        ON UPDATE CASCADE,

    FOREIGN KEY (grantee_id) REFERENCES People(person_id)
        ON UPDATE CASCADE
);

DROP TRIGGER IF EXISTS chk_not_self_grant;

DELIMITER $$

CREATE TRIGGER chk_not_self_grant
BEFORE INSERT ON Grants
FOR EACH ROW
BEGIN
    IF (NEW.granter_id = NEW.grantee_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cannot reward yourself!';
    END IF;
END$$

DELIMITER ;

-- ==================================================== LAND DEEDS ====================================================

CREATE TABLE IF NOT EXISTS LandDeeds
(
    sale_id                     INT PRIMARY KEY AUTO_INCREMENT,
    seller_id                   INT NOT NULL,
    buyer_id                    INT NOT NULL,
    land_id                     INT NOT NULL,
    transfer_date               DATE NOT NULL,
    consideration_farthings     BIGINT NOT NULL
                                    CHECK(consideration_farthings > 0),

    FOREIGN KEY (seller_id) REFERENCES People(person_id)
        ON UPDATE CASCADE,

    FOREIGN KEY (buyer_id) REFERENCES People(person_id)
        ON UPDATE CASCADE,

    FOREIGN KEY (land_id) REFERENCES Lands(land_id)
        ON UPDATE CASCADE
);

DROP TRIGGER IF EXISTS chk_not_self_sell;

DELIMITER $$

CREATE TRIGGER chk_not_self_sell
BEFORE INSERT ON LandDeeds
FOR EACH ROW
BEGIN
    IF (NEW.seller_id = NEW.buyer_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cannot sell land to yourself!';
    END IF;
END$$

DELIMITER ;

DELIMITER $$

DROP TRIGGER IF EXISTS trg_land_sale$$

CREATE TRIGGER trg_land_sale
AFTER INSERT ON LandDeeds
FOR EACH ROW
BEGIN
    UPDATE Lands
    SET owner_id = NEW.buyer_id
    WHERE land_id = NEW.land_id;
END$$

DROP TRIGGER IF EXISTS trg_check_land_fertility$$

CREATE TRIGGER trg_check_land_fertility
BEFORE INSERT ON Production
FOR EACH ROW
BEGIN
    IF (SELECT fertility_level FROM Lands WHERE land_id = NEW.land_id) = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Barren land! Cannot be planted.';
    END IF;
END$$

DELIMITER ;
