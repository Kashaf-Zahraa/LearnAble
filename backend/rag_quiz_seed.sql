BEGIN;

-- Sample Grade 4 Science questions. Stable IDs make this seed repeatable.
INSERT INTO questions (question_id, subject_id, grade, lesson_id, question_text, question_type, options, correct_answer, explanation)
SELECT v.id::uuid, 'science', 'Grade 4', v.lesson_id::uuid, v.question, 'mcq', v.options::jsonb, v.answer, v.explanation
FROM (VALUES
('50000000-0000-4000-8000-000000000001','40000000-0000-4000-8000-000000000001','Which part of a plant absorbs water from the soil?','["Roots","Flowers","Fruit","Leaves"]','Roots','Roots absorb water from the soil.'),
('50000000-0000-4000-8000-000000000002','40000000-0000-4000-8000-000000000001','Which part supports the plant and carries water?','["Seed","Stem","Flower","Fruit"]','Stem','The stem supports the plant and carries water.'),
('50000000-0000-4000-8000-000000000003','40000000-0000-4000-8000-000000000001','Which part mainly makes food for the plant?','["Roots","Fruit","Leaves","Seeds"]','Leaves','Leaves make food for the plant.'),
('50000000-0000-4000-8000-000000000004','40000000-0000-4000-8000-000000000001','What can grow into a new plant?','["A stone","A seed","A drop of water","A piece of plastic"]','A seed','Seeds can grow into new plants.'),
('50000000-0000-4000-8000-000000000005','40000000-0000-4000-8000-000000000001','If roots cannot absorb water, which other plant part cannot carry that water to the leaves?','["Flower","Fruit","Seed","Stem"]','Stem','The stem carries water absorbed by the roots to other parts of the plant.'),
('50000000-0000-4000-8000-000000000006','40000000-0000-4000-8000-000000000002','What is the green pigment that absorbs light energy?','["Glucose","Chlorophyll","Oxygen","Starch"]','Chlorophyll','Chlorophyll absorbs light energy for photosynthesis.'),
('50000000-0000-4000-8000-000000000007','40000000-0000-4000-8000-000000000002','Which gas is released during photosynthesis?','["Carbon dioxide","Nitrogen","Oxygen","Helium"]','Oxygen','Plants release oxygen during photosynthesis.'),
('50000000-0000-4000-8000-000000000008','40000000-0000-4000-8000-000000000002','What sugar does a plant make during photosynthesis?','["Glucose","Salt","Protein","Water"]','Glucose','Photosynthesis produces glucose, which plants use for energy and growth.'),
('50000000-0000-4000-8000-000000000009','40000000-0000-4000-8000-000000000002','What happens to photosynthesis when a plant receives very little light?','["It speeds up","It slows down","It produces more glucose","It needs no water"]','It slows down','With less light energy available, photosynthesis slows down.'),
('50000000-0000-4000-8000-000000000010','40000000-0000-4000-8000-000000000003','What is the process of a seed beginning to grow called?','["Pollination","Germination","Photosynthesis","Dispersal"]','Germination','Germination is when a seed begins to grow.'),
('50000000-0000-4000-8000-000000000011','40000000-0000-4000-8000-000000000003','What does a seed need to germinate?','["Water, oxygen and suitable temperature","Plastic and metal","Only sunlight","Only dry soil"]','Water, oxygen and suitable temperature','Seeds need water, oxygen and a suitable temperature for germination.'),
('50000000-0000-4000-8000-000000000012','40000000-0000-4000-8000-000000000003','In which direction does the young root usually grow?','["Upward","Downward","Toward the flower","Out of the seed into the air"]','Downward','The young root grows downward while the shoot grows upward.'),
('50000000-0000-4000-8000-000000000013','40000000-0000-4000-8000-000000000003','What is the transfer of pollen called?','["Germination","Dispersal","Pollination","Photosynthesis"]','Pollination','Pollination is the transfer of pollen.'),
('50000000-0000-4000-8000-000000000014','40000000-0000-4000-8000-000000000003','Why is seed dispersal useful?','["It stops seeds growing","It prevents flowering","It removes all water","It helps seeds spread to new places"]','It helps seeds spread to new places','Seed dispersal allows seeds to spread away from the parent plant.')
) AS v(id, lesson_id, question, options, answer, explanation)
ON CONFLICT (question_id) DO NOTHING;

-- Set initial difficulty only when a rating row does not already exist.
INSERT INTO question_elo (question_id, rating)
SELECT v.id::uuid, v.rating
FROM (VALUES
('50000000-0000-4000-8000-000000000001',1000),
('50000000-0000-4000-8000-000000000002',1000),
('50000000-0000-4000-8000-000000000003',1200),
('50000000-0000-4000-8000-000000000004',1200),
('50000000-0000-4000-8000-000000000005',1400),
('50000000-0000-4000-8000-000000000006',1200),
('50000000-0000-4000-8000-000000000007',1000),
('50000000-0000-4000-8000-000000000008',1200),
('50000000-0000-4000-8000-000000000009',1400),
('50000000-0000-4000-8000-000000000010',1000),
('50000000-0000-4000-8000-000000000011',1200),
('50000000-0000-4000-8000-000000000012',1000),
('50000000-0000-4000-8000-000000000013',1200),
('50000000-0000-4000-8000-000000000014',1400)
) AS v(id, rating)
ON CONFLICT (question_id) DO NOTHING;

COMMIT;
