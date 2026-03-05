/****************************************************************************************
CALCUL AUTOMATIQUE DES HEURES DE TRAVAIL
BASE : GestionPresenceSecure
****************************************************************************************/

USE GestionPresenceSecure;


/****************************************************************************************
 TABLE PARAMETRES HORAIRES ENTREPRISE
****************************************************************************************/

CREATE TABLE ParametresTravail
(
    HeureDebut TIME DEFAULT '08:00:00',
    HeureFin TIME DEFAULT '17:00:00',
    DureeJourTravail INT DEFAULT 8
);

INSERT INTO ParametresTravail VALUES ('08:00','17:00',8);



/****************************************************************************************
 VUE CALCUL PRESENCE JOURNALIERE
****************************************************************************************/

CREATE VIEW Vue_HeuresTravail
AS
SELECT

    e.IdEmploye,
    e.Matricule,

    CAST(p.DateHeurePassage AS DATE) AS DateTravail,

    MIN(CASE WHEN p.TypePassage = 'ENTREE'
        THEN p.DateHeurePassage END) AS HeureEntree,

    MAX(CASE WHEN p.TypePassage = 'SORTIE'
        THEN p.DateHeurePassage END) AS HeureSortie,

    DATEDIFF
    (
        MINUTE,
        MIN(CASE WHEN p.TypePassage = 'ENTREE' THEN p.DateHeurePassage END),
        MAX(CASE WHEN p.TypePassage = 'SORTIE' THEN p.DateHeurePassage END)
    ) / 60.0 AS HeuresTravaillees

FROM Presences p
JOIN Employes e
ON p.IdEmploye = e.IdEmploye

GROUP BY
e.IdEmploye,
e.Matricule,
CAST(p.DateHeurePassage AS DATE);



/****************************************************************************************
 VUE CALCUL RETARD
****************************************************************************************/

CREATE VIEW Vue_Retards
AS
SELECT

v.IdEmploye,
v.Matricule,
v.DateTravail,
v.HeureEntree,

DATEDIFF
(
MINUTE,
CAST(CONVERT(VARCHAR(10),v.DateTravail) + ' 08:00:00' AS DATETIME),
v.HeureEntree
) AS MinutesRetard

FROM Vue_HeuresTravail v
WHERE v.HeureEntree >
CAST(CONVERT(VARCHAR(10),v.DateTravail) + ' 08:00:00' AS DATETIME);



/****************************************************************************************
 VUE HEURES SUPPLEMENTAIRES
****************************************************************************************/

CREATE VIEW Vue_HeuresSupplementaires
AS
SELECT

v.IdEmploye,
v.Matricule,
v.DateTravail,
v.HeuresTravaillees,

CASE
WHEN v.HeuresTravaillees > 8
THEN v.HeuresTravaillees - 8
ELSE 0
END AS HeuresSupp

FROM Vue_HeuresTravail v;



/****************************************************************************************
 RAPPORT COMPLET PRESENCE
****************************************************************************************/

CREATE VIEW RapportPresence
AS
SELECT

v.IdEmploye,
v.Matricule,
v.DateTravail,
v.HeureEntree,
v.HeureSortie,
v.HeuresTravaillees,

ISNULL(r.MinutesRetard,0) AS RetardMinutes,

ISNULL(h.HeuresSupp,0) AS HeuresSupplementaires

FROM Vue_HeuresTravail v

LEFT JOIN Vue_Retards r
ON v.IdEmploye = r.IdEmploye
AND v.DateTravail = r.DateTravail

LEFT JOIN Vue_HeuresSupplementaires h
ON v.IdEmploye = h.IdEmploye
AND v.DateTravail = h.DateTravail;



/****************************************************************************************
 EXEMPLES D’UTILISATION
****************************************************************************************/

-- rapport journalier
SELECT * FROM RapportPresence
WHERE DateTravail = CAST(GETDATE() AS DATE);


-- rapport mensuel
SELECT *
FROM RapportPresence
WHERE MONTH(DateTravail) = MONTH(GETDATE());


-- total heures employé
SELECT
Matricule,
SUM(HeuresTravaillees) AS TotalHeures
FROM RapportPresence
GROUP BY Matricule;
