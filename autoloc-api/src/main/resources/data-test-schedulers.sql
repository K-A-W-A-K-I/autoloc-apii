-- =================================================================
-- Script de données de test pour les Services Planifiés (Schedulers)
-- =================================================================
-- Ce script crée des données spécifiques pour tester :
-- 1. ContratSchedulerService (contrats expirant sous 48h)
-- 2. VehiculeSchedulerService (libération véhicules + clôture réservations)
-- =================================================================

-- Nettoyer les données de test précédentes (optionnel)
-- DELETE FROM contrat WHERE numero_contrat LIKE 'TEST-SCHEDULER-%';
-- DELETE FROM reservation WHERE lieu_depart = 'TEST-SCHEDULER';
-- DELETE FROM client WHERE email LIKE '%scheduler-test.com';

-- =================================================================
-- PARTIE 1 : Données pour ContratSchedulerService
-- =================================================================

-- Client pour les tests de contrats
INSERT INTO client (nom, prenom, num_permis, email, adresse, code_postal, telephone)
VALUES ('TestContrat', 'Alice', 'PERMIS-CONTRAT-001', 'alice.contrat@scheduler-test.com', '10 Rue Contrat', '1001', '71111111');

SET @clientContratId = LAST_INSERT_ID();

-- Récupérer un véhicule disponible (ou utiliser l'ID 1 si vous connaissez déjà un véhicule)
-- Si vous n'avez pas de véhicule, décommentez ci-dessous pour en créer un
/*
INSERT INTO vehicule (marque, modele, annee, immatriculation, kilometrage, prix_journalier, statut, categorie)
VALUES ('Renault', 'Clio Test', 2023, 'TEST-001-TUN', 5000, 80.00, 'DISPONIBLE', 'ECONOMIQUE');
SET @vehiculeContratId = LAST_INSERT_ID();
*/

-- Utiliser un véhicule existant (changez l'ID si nécessaire)
SET @vehiculeContratId = 1;

-- Réservation pour le contrat (en cours, date normale)
INSERT INTO reservation (date_debut, date_fin, lieu_depart, lieu_retour, statut, client_id, vehicule_id)
VALUES (
    CURDATE(),                              -- Aujourd'hui
    DATE_ADD(CURDATE(), INTERVAL 7 DAY),    -- Dans 7 jours
    'TEST-SCHEDULER',
    'TEST-SCHEDULER',
    'EN_COURS',
    @clientContratId,
    @vehiculeContratId
);

SET @reservationContratId = LAST_INSERT_ID();

-- CONTRAT EXPIRANT DANS 1 JOUR (sera détecté par le scheduler)
INSERT INTO contrat (numero_contrat, date_signature, date_debut, date_fin, montant_total, conditions, reservation_id)
VALUES (
    CONCAT('TEST-SCHEDULER-CONTRAT-1J-', UNIX_TIMESTAMP()),
    CURDATE(),
    CURDATE(),
    DATE_ADD(CURDATE(), INTERVAL 1 DAY),    -- Expire demain (< 48h)
    560.00,
    'Contrat de test - expire dans 1 jour',
    @reservationContratId
);

-- CONTRAT EXPIRANT DANS 2 JOURS (sera aussi détecté)
INSERT INTO contrat (numero_contrat, date_signature, date_debut, date_fin, montant_total, conditions, reservation_id)
VALUES (
    CONCAT('TEST-SCHEDULER-CONTRAT-2J-', UNIX_TIMESTAMP()),
    CURDATE(),
    CURDATE(),
    DATE_ADD(CURDATE(), INTERVAL 2 DAY),    -- Expire dans 2 jours (= 48h)
    560.00,
    'Contrat de test - expire dans 2 jours',
    @reservationContratId
);

-- Contrat expirant dans 5 jours (ne sera PAS détecté car > 48h)
INSERT INTO contrat (numero_contrat, date_signature, date_debut, date_fin, montant_total, conditions, reservation_id)
VALUES (
    CONCAT('TEST-SCHEDULER-CONTRAT-5J-', UNIX_TIMESTAMP()),
    CURDATE(),
    CURDATE(),
    DATE_ADD(CURDATE(), INTERVAL 5 DAY),    -- Expire dans 5 jours (> 48h)
    560.00,
    'Contrat de test - expire dans 5 jours (ne sera pas détecté)',
    @reservationContratId
);

-- =================================================================
-- PARTIE 2 : Données pour VehiculeSchedulerService
-- =================================================================

-- Client pour les tests de libération de véhicules
INSERT INTO client (nom, prenom, num_permis, email, adresse, code_postal, telephone)
VALUES ('TestVehicule', 'Bob', 'PERMIS-VEHICULE-001', 'bob.vehicule@scheduler-test.com', '20 Rue Vehicule', '1002', '72222222');

SET @clientVehiculeId = LAST_INSERT_ID();

-- Créer 2 véhicules de test pour simuler des locations terminées
INSERT INTO vehicule (marque, modele, annee, immatriculation, kilometrage, prix_journalier, statut, categorie)
VALUES 
    ('Peugeot', '208 Test Scheduler', 2022, 'SCHED-001-TUN', 15000, 90.00, 'LOUE', 'ECONOMIQUE'),
    ('Citroën', 'C3 Test Scheduler', 2023, 'SCHED-002-TUN', 8000, 95.00, 'LOUE', 'ECONOMIQUE');

SET @vehiculeTest1Id = LAST_INSERT_ID();
SET @vehiculeTest2Id = @vehiculeTest1Id + 1;

-- RÉSERVATION 1 : Terminée hier (sera traitée par le scheduler)
INSERT INTO reservation (date_debut, date_fin, lieu_depart, lieu_retour, statut, client_id, vehicule_id)
VALUES (
    DATE_SUB(CURDATE(), INTERVAL 5 DAY),    -- Il y a 5 jours
    DATE_SUB(CURDATE(), INTERVAL 1 DAY),    -- Hier (date passée)
    'TEST-SCHEDULER',
    'TEST-SCHEDULER',
    'EN_COURS',                              -- Statut EN_COURS (sera changé à TERMINEE)
    @clientVehiculeId,
    @vehiculeTest1Id
);

SET @reservationTest1Id = LAST_INSERT_ID();

-- RÉSERVATION 2 : Terminée il y a 3 jours (sera aussi traitée)
INSERT INTO reservation (date_debut, date_fin, lieu_depart, lieu_retour, statut, client_id, vehicule_id)
VALUES (
    DATE_SUB(CURDATE(), INTERVAL 7 DAY),    -- Il y a 7 jours
    DATE_SUB(CURDATE(), INTERVAL 3 DAY),    -- Il y a 3 jours (date passée)
    'TEST-SCHEDULER',
    'TEST-SCHEDULER',
    'EN_COURS',                              -- Statut EN_COURS (sera changé à TERMINEE)
    @clientVehiculeId,
    @vehiculeTest2Id
);

SET @reservationTest2Id = LAST_INSERT_ID();

-- Réservation 3 : En cours mais pas terminée (ne sera PAS traitée)
INSERT INTO reservation (date_debut, date_fin, lieu_depart, lieu_retour, statut, client_id, vehicule_id)
VALUES (
    DATE_SUB(CURDATE(), INTERVAL 2 DAY),    -- Il y a 2 jours
    DATE_ADD(CURDATE(), INTERVAL 3 DAY),    -- Dans 3 jours (date future)
    'TEST-SCHEDULER',
    'TEST-SCHEDULER',
    'EN_COURS',                              -- EN_COURS mais date pas passée
    @clientVehiculeId,
    @vehiculeTest1Id
);

-- Contrats associés aux réservations terminées
INSERT INTO contrat (numero_contrat, date_signature, date_debut, date_fin, montant_total, conditions, reservation_id)
VALUES 
    (CONCAT('TEST-SCHEDULER-LIBRE-1-', UNIX_TIMESTAMP()), CURDATE(), DATE_SUB(CURDATE(), INTERVAL 5 DAY), DATE_SUB(CURDATE(), INTERVAL 1 DAY), 450.00, 'Test libération 1', @reservationTest1Id),
    (CONCAT('TEST-SCHEDULER-LIBRE-2-', UNIX_TIMESTAMP()), CURDATE(), DATE_SUB(CURDATE(), INTERVAL 7 DAY), DATE_SUB(CURDATE(), INTERVAL 3 DAY), 380.00, 'Test libération 2', @reservationTest2Id);

-- =================================================================
-- VÉRIFICATION DES DONNÉES CRÉÉES
-- =================================================================

-- Vérifier les contrats expirant sous 48h
SELECT 
    'CONTRATS EXPIRANT SOUS 48H' AS verification,
    c.id AS contrat_id,
    c.numero_contrat,
    c.date_fin,
    DATEDIFF(c.date_fin, CURDATE()) AS jours_restants,
    r.id AS reservation_id
FROM contrat c
LEFT JOIN reservation r ON c.reservation_id = r.id
WHERE c.date_fin BETWEEN CURDATE() AND DATE_ADD(CURDATE(), INTERVAL 2 DAY)
  AND c.numero_contrat LIKE 'TEST-SCHEDULER-%';

-- Vérifier les réservations à terminer et véhicules à libérer
SELECT 
    'RESERVATIONS A TERMINER' AS verification,
    r.id AS reservation_id,
    r.date_fin,
    r.statut AS reservation_statut,
    v.id AS vehicule_id,
    v.immatriculation,
    v.statut AS vehicule_statut,
    CASE 
        WHEN r.date_fin < CURDATE() AND r.statut = 'EN_COURS' THEN '✅ Sera traitée'
        ELSE '❌ Ne sera pas traitée'
    END AS sera_traitee
FROM reservation r
LEFT JOIN vehicule v ON r.vehicule_id = v.id
WHERE r.lieu_depart = 'TEST-SCHEDULER';

-- =================================================================
-- RÉSUMÉ
-- =================================================================
SELECT 
    '✅ DONNÉES DE TEST CRÉÉES AVEC SUCCÈS' AS message,
    CONCAT(
        '- ', 
        (SELECT COUNT(*) FROM contrat WHERE numero_contrat LIKE 'TEST-SCHEDULER-%' AND date_fin BETWEEN CURDATE() AND DATE_ADD(CURDATE(), INTERVAL 2 DAY)),
        ' contrat(s) expirant sous 48h'
    ) AS contrats,
    CONCAT(
        '- ',
        (SELECT COUNT(*) FROM reservation WHERE lieu_depart = 'TEST-SCHEDULER' AND statut = 'EN_COURS' AND date_fin < CURDATE()),
        ' réservation(s) à terminer'
    ) AS reservations,
    CONCAT(
        '- ',
        (SELECT COUNT(*) FROM vehicule WHERE immatriculation LIKE 'SCHED-%' AND statut = 'LOUE'),
        ' véhicule(s) à libérer'
    ) AS vehicules;

-- =================================================================
-- NOTES
-- =================================================================
-- Après exécution du VehiculeSchedulerService :
-- - Les réservations avec date_fin < CURDATE() passeront à statut TERMINEE
-- - Les véhicules associés passeront à statut DISPONIBLE
--
-- Après exécution du ContratSchedulerService :
-- - Vous verrez dans les logs les contrats expirant dans les 48h
--
-- Pour retester, vous pouvez réexécuter ce script ou modifier les dates :
-- UPDATE contrat SET date_fin = DATE_ADD(CURDATE(), INTERVAL 1 DAY) WHERE id = X;
-- UPDATE reservation SET date_fin = DATE_SUB(CURDATE(), INTERVAL 1 DAY), statut = 'EN_COURS' WHERE id = Y;
-- =================================================================
