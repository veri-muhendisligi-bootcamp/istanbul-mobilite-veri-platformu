-- Günlük hat tablosu: her gün ve her hat için bir satır.
-- Geçen pazartesi bu tablo iki ifadeyle kurulmuştu: Ocak için CREATE TABLE, Şubat için INSERT. Model tek bir SELECT.
SELECT transition_date AS gun, line_name AS hat,
       sum(number_of_passage) AS yolculuk,
       sum(number_of_passenger) AS yolcu
FROM {{ ref('toplu_ulasim') }}
GROUP BY transition_date, line_name
