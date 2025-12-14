USE bibliotheque;

SELECT COUNT(*) AS total_abonnes
FROM abonne;

SELECT AVG(nb) AS moyenne_emprunts
FROM (
  SELECT COUNT(*) AS nb
  FROM emprunt
  GROUP BY abonne_id
) AS sous;

SELECT abonne_id, COUNT(*) AS nbre
FROM emprunt
GROUP BY abonne_id;

SELECT auteur_id, COUNT(*) AS total_ouvrages
FROM ouvrage
GROUP BY auteur_id;

SELECT abonne_id, COUNT(*) AS nbre
FROM emprunt
GROUP BY abonne_id
HAVING COUNT(*) >= 3;

SELECT auteur_id, COUNT(*) AS total_ouvrages
FROM ouvrage
GROUP BY auteur_id
HAVING COUNT(*) > 5;

SELECT a.nom, COUNT(e.ouvrage_id) AS emprunts
FROM abonne a
LEFT JOIN emprunt e ON e.abonne_id = a.id
GROUP BY a.id, a.nom;

SELECT au.nom, COUNT(e.ouvrage_id) AS total_emprunts
FROM auteur au
JOIN ouvrage o ON o.auteur_id = au.id
LEFT JOIN emprunt e ON e.ouvrage_id = o.id
GROUP BY au.id, au.nom;

SELECT 
  ROUND(
    COUNT(DISTINCT e.ouvrage_id) * 100 / COUNT(DISTINCT o.id),
    2
  ) AS pct_empruntes
FROM ouvrage o
LEFT JOIN emprunt e ON e.ouvrage_id = o.id;

SELECT a.nom, COUNT(*) AS nbre_emprunts
FROM abonne a
JOIN emprunt e ON e.abonne_id = a.id
GROUP BY a.id, a.nom
ORDER BY nbre_emprunts DESC
LIMIT 3;

WITH stats AS (
  SELECT o.auteur_id,
         COUNT(e.ouvrage_id) AS emprunts,
         COUNT(DISTINCT o.id) AS ouvrages
  FROM ouvrage o
  LEFT JOIN emprunt e ON e.ouvrage_id = o.id
  GROUP BY o.auteur_id
)
SELECT auteur_id,
       emprunts / ouvrages AS moyenne
FROM stats
WHERE emprunts / ouvrages > 2;

SELECT DAYOFWEEK(date_debut) AS jour,
       COUNT(*) AS total
FROM emprunt
GROUP BY DAYOFWEEK(date_debut);

SELECT MONTH(date_debut) AS mois,
       COUNT(*) AS total
FROM emprunt
WHERE YEAR(date_debut) = 2025
GROUP BY MONTH(date_debut);

SELECT COUNT(*) AS ouvrages_jamais_empruntes
FROM ouvrage o
LEFT JOIN emprunt e ON e.ouvrage_id = o.id
WHERE e.ouvrage_id IS NULL;

WITH base AS (
  SELECT YEAR(date_debut) AS annee,
         MONTH(date_debut) AS mois,
         ouvrage_id,
         abonne_id
  FROM emprunt
  WHERE YEAR(date_debut) = 2025
),
agg AS (
  SELECT annee,
         mois,
         COUNT(*) AS total_emprunts,
         COUNT(DISTINCT abonne_id) AS abonnes_actifs
  FROM base
  GROUP BY annee, mois
),
ouvrages_mois AS (
  SELECT annee,
         mois,
         ouvrage_id,
         COUNT(*) AS nb
  FROM base
  GROUP BY annee, mois, ouvrage_id
),
ranked AS (
  SELECT annee,
         mois,
         ouvrage_id,
         nb,
         ROW_NUMBER() OVER (PARTITION BY annee, mois ORDER BY nb DESC) AS rn
  FROM ouvrages_mois
),
top3 AS (
  SELECT r.annee,
         r.mois,
         GROUP_CONCAT(o.titre ORDER BY r.nb DESC SEPARATOR ', ') AS top_ouvrages
  FROM ranked r
  JOIN ouvrage o ON o.id = r.ouvrage_id
  WHERE r.rn <= 3
  GROUP BY r.annee, r.mois
),
pct AS (
  SELECT b.annee,
         b.mois,
         ROUND(
           COUNT(DISTINCT b.ouvrage_id) * 100 /
           (SELECT COUNT(*) FROM ouvrage),
           2
         ) AS pct_empruntes
  FROM base b
  GROUP BY b.annee, b.mois
)
SELECT a.annee,
       a.mois,
       a.total_emprunts,
       a.abonnes_actifs,
       ROUND(a.total_emprunts / a.abonnes_actifs, 2) AS moyenne_par_abonne,
       p.pct_empruntes,
       t.top_ouvrages
FROM agg a
LEFT JOIN pct p ON p.annee = a.annee AND p.mois = a.mois
LEFT JOIN top3 t ON t.annee = a.annee AND t.mois = a.mois
ORDER BY a.annee, a.mois;
