BEGIN;

-- Sample Grade 4 Science course
INSERT INTO courses (id, subject_id, title)
VALUES (
    '10000000-0000-4000-8000-000000000001',
    'science',
    'Grade 4 Science'
)
ON CONFLICT (id) DO NOTHING;


-- Topic: Living Things
INSERT INTO topics (id, course_id, title)
VALUES (
    '20000000-0000-4000-8000-000000000001',
    '10000000-0000-4000-8000-000000000001',
    'Living Things'
)
ON CONFLICT (id) DO NOTHING;


-- Chapter: Plants
INSERT INTO chapters (id, topic_id, title)
VALUES (
    '30000000-0000-4000-8000-000000000001',
    '20000000-0000-4000-8000-000000000001',
    'Plants'
)
ON CONFLICT (id) DO NOTHING;


-- Lesson 1: Parts of a Plant
INSERT INTO lessons (
    id, chapter_id, title, canonical_content
)
VALUES (
    '40000000-0000-4000-8000-000000000001',
    '30000000-0000-4000-8000-000000000001',
    'Parts of a Plant',
    $lesson$
Plants are living things that grow and need water,
air, sunlight, and nutrients to survive.

Roots hold the plant firmly in the soil. They absorb
water and minerals from the soil. Some plants, such
as carrots, store food in their roots.

The stem supports the plant and keeps it upright.
It transports water and minerals from the roots
to the leaves. It also carries sugars made in the
leaves to other parts of the plant.

Leaves are the main food-making parts of most plants.
They contain chlorophyll, a green pigment that helps
capture sunlight.

Flowers help flowering plants reproduce. After
pollination and fertilization, some flowers develop
into fruits containing seeds.

Fruits protect seeds and can help spread them.
Seeds can grow into new plants when conditions
are suitable.

Each part of a plant performs an important function
that helps the plant survive, grow, and reproduce.
$lesson$
)
ON CONFLICT (id) DO NOTHING;


-- Lesson 2: Photosynthesis
INSERT INTO lessons (
    id, chapter_id, title, canonical_content
)
VALUES (
    '40000000-0000-4000-8000-000000000002',
    '30000000-0000-4000-8000-000000000001',
    'Photosynthesis',
    $lesson$
Photosynthesis is the process through which green
plants use light energy to make their own food.

Plants need sunlight, water, and carbon dioxide
for photosynthesis.

Roots absorb water from the soil. The stem carries
water to the leaves. Carbon dioxide enters the leaves
through tiny openings called stomata.

Chlorophyll is the green pigment found in plants.
It absorbs light energy from the sun.

Using light energy, plants convert water and carbon
dioxide into glucose and oxygen.

Glucose is a type of sugar that plants use for energy,
growth, and making other substances. Plants can also
store some of this sugar as starch.

Oxygen is released into the air during photosynthesis.
Humans and animals need oxygen for respiration.

Photosynthesis is important because it provides food
for plants and supports many food chains.

Without enough light, photosynthesis slows down.
Plants also need sufficient water and carbon dioxide
to carry out this process.
$lesson$
)
ON CONFLICT (id) DO NOTHING;


-- Lesson 3: Plant Life Cycle
INSERT INTO lessons (
    id, chapter_id, title, canonical_content
)
VALUES (
    '40000000-0000-4000-8000-000000000003',
    '30000000-0000-4000-8000-000000000001',
    'Plant Life Cycle',
    $lesson$
The plant life cycle describes the stages through
which a plant grows and produces new plants.

The life cycle of a flowering plant often begins
with a seed. A seed contains a young plant and
stored food.

Germination is the process in which a seed begins
to grow. Most seeds need water, oxygen, and a
suitable temperature to germinate.

During germination, a root usually grows downward
into the soil. A shoot grows upward.

The young plant is called a seedling. It develops
leaves and begins making food through photosynthesis.

As the seedling grows, it becomes a mature plant.
A mature flowering plant can produce flowers.

Pollination occurs when pollen is transferred from
the anther to the stigma of a flower. Wind, insects,
and other animals can help with pollination.

After fertilization, seeds develop. In many flowering
plants, fruits form around the seeds.

Seed dispersal is the movement of seeds away from
the parent plant. Seeds may be dispersed by wind,
water, animals, or other mechanisms.

When a seed reaches suitable conditions, it can
germinate and begin a new plant life cycle.
$lesson$
)
ON CONFLICT (id) DO NOTHING;


-- Connect the existing relevant Science quiz question
-- to the Photosynthesis lesson.
UPDATE questions
SET lesson_id = '40000000-0000-4000-8000-000000000002'
WHERE subject_id = 'science'
  AND grade = 'Grade 4'
  AND question_text = 'What do plants need to make food?'
  AND lesson_id IS NULL;

COMMIT;