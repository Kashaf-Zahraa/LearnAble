-- LearnAble: Kindergarten + Grade 1 content (English, Math, Creative Arts).
-- Repeat-safe: fixed IDs from md5(natural key) + ON CONFLICT DO NOTHING. Only ADDS rows.
-- Run AFTER 002_grade_subjects.sql.
BEGIN;

-- 1. Courses (one per grade + subject)
INSERT INTO courses (id, subject_id, grade, title)
SELECT md5('course|'||v.grade||'|'||v.subj)::uuid, v.subj, v.grade, v.title
FROM (VALUES
('Kindergarten', 'english', 'Kindergarten English'),
('Kindergarten', 'math', 'Kindergarten Math'),
('Kindergarten', 'arts', 'Kindergarten Creative Arts'),
('Grade 1', 'english', 'Grade 1 English'),
('Grade 1', 'math', 'Grade 1 Math'),
('Grade 1', 'arts', 'Grade 1 Creative Arts')
) AS v(grade, subj, title)
ON CONFLICT DO NOTHING;

-- 2. Topics (one per course)
INSERT INTO topics (id, course_id, title)
SELECT md5('topic|'||v.grade||'|'||v.subj)::uuid, md5('course|'||v.grade||'|'||v.subj)::uuid, v.title
FROM (VALUES
('Kindergarten', 'english', 'Kindergarten English'),
('Kindergarten', 'math', 'Kindergarten Math'),
('Kindergarten', 'arts', 'Kindergarten Creative Arts'),
('Grade 1', 'english', 'Grade 1 English'),
('Grade 1', 'math', 'Grade 1 Math'),
('Grade 1', 'arts', 'Grade 1 Creative Arts')
) AS v(grade, subj, title)
ON CONFLICT DO NOTHING;

-- 3. Chapters
INSERT INTO chapters (id, topic_id, title, sort_order)
SELECT md5('chapter|'||v.grade||'|'||v.subj||'|'||v.ch)::uuid, md5('topic|'||v.grade||'|'||v.subj)::uuid, v.title, v.ch
FROM (VALUES
('Kindergarten', 'english', 1, 'Letters and Sounds'),
('Kindergarten', 'math', 1, 'Counting and Shapes'),
('Kindergarten', 'arts', 1, 'Colors and Drawing'),
('Grade 1', 'english', 1, 'Words and Sentences'),
('Grade 1', 'english', 2, 'Opposites and Rhymes'),
('Grade 1', 'math', 1, 'Numbers to 20'),
('Grade 1', 'math', 2, 'Shapes and Measuring'),
('Grade 1', 'arts', 1, 'Colors and Mixing'),
('Grade 1', 'arts', 2, 'Making Art')
) AS v(grade, subj, ch, title)
ON CONFLICT DO NOTHING;

-- 4. Lessons
INSERT INTO lessons (id, chapter_id, title, canonical_content, sort_order)
SELECT md5('lesson|'||v.grade||'|'||v.subj||'|'||v.ch||'|'||v.ls)::uuid, md5('chapter|'||v.grade||'|'||v.subj||'|'||v.ch)::uuid, v.title, v.content, v.ls
FROM (VALUES
('Kindergarten', 'english', 1, 1, 'Letters A to E', 'Letters help us read and write. The first five letters are A, B, C, D and E. A is for Apple. B is for Ball. C is for Cat. D is for Dog. E is for Egg. Each letter makes its own sound.'),
('Kindergarten', 'english', 1, 2, 'Letters F to J', 'The next letters are F, G, H, I and J. F is for Fish. G is for Goat. H is for Hat. I is for Ice. J is for Jam. Say each word slowly and listen to the first sound.'),
('Kindergarten', 'math', 1, 1, 'Counting 1 to 10', 'We use numbers to count. The numbers are 1, 2, 3, 4, 5, 6, 7, 8, 9 and 10. We have 5 fingers on one hand. We have 10 fingers on two hands. A bigger number means more things.'),
('Kindergarten', 'math', 1, 2, 'Shapes', 'Shapes are all around us. A circle is round like a ball. A square has 4 equal sides. A triangle has 3 sides. A rectangle has 4 sides too, but two sides are longer.'),
('Kindergarten', 'arts', 1, 1, 'Colors', 'Colors make our world bright. The sky is blue on a sunny day. A banana is yellow. Grass is green. When we mix blue and yellow, we get green.'),
('Kindergarten', 'arts', 1, 2, 'Drawing Lines and Shapes', 'We can draw with crayons and pencils on paper. A straight line goes in one direction. A wavy line goes up and down like water. We can draw a circle to make the sun.'),
('Grade 1', 'english', 1, 1, 'Nouns: Naming Words', 'A noun is a naming word. It names a person, a place or a thing. Teacher and girl are persons. School and park are places. Dog and table are things.'),
('Grade 1', 'english', 1, 2, 'Sentences', 'A sentence tells a full idea. It starts with a capital letter. It usually ends with a full stop. For example: The cat sleeps.'),
('Grade 1', 'english', 2, 1, 'Opposites', 'Opposite words have a very different meaning. Big is the opposite of small. Up is the opposite of down. Day is the opposite of night.'),
('Grade 1', 'english', 2, 2, 'Rhyming Words', 'Rhyming words have the same ending sound. Cat and hat rhyme. Sun and run rhyme. Bee and tree rhyme.'),
('Grade 1', 'math', 1, 1, 'Counting to 20', 'We can count past 10. After 10 comes 11, then 12, 13, 14 and so on up to 20. The number before 20 is 19. A smaller number comes earlier when we count.'),
('Grade 1', 'math', 1, 2, 'Adding Small Numbers', 'Adding means putting numbers together. The sign for adding is +. If you have 2 apples and get 3 more, you have 5 apples. So 2 + 3 = 5.'),
('Grade 1', 'math', 2, 1, '2D Shapes', 'A triangle has 3 sides and 3 corners. A square has 4 equal sides. A rectangle has 4 sides. A circle is round and has no corners.'),
('Grade 1', 'math', 2, 2, 'Long and Short', 'We use words like long and short to compare things. A bus is longer than a pencil. A mouse is shorter than a giraffe. We can measure length with a ruler.'),
('Grade 1', 'arts', 1, 1, 'Primary Colors', 'Red, blue and yellow are the primary colors. There are 3 primary colors. We can mix them to make other colors. Green is not a primary color because we make it by mixing.'),
('Grade 1', 'arts', 1, 2, 'Mixing Colors', 'When we mix two colors, we get a new color. Red and yellow make orange. Blue and red make purple. Blue and yellow make green.'),
('Grade 1', 'arts', 2, 1, 'Drawing and Patterns', 'A pattern repeats again and again. Red, blue, red, blue is a pattern. We can make patterns with shapes, colors and lines.'),
('Grade 1', 'arts', 2, 2, 'Paper Crafts', 'We can make nice things from paper. We cut paper with safety scissors. We stick paper with glue. Folding paper into a bird or boat is called origami.')
) AS v(grade, subj, ch, ls, title, content)
ON CONFLICT DO NOTHING;

-- 5. Questions (grade text must match learners.grade exactly)
INSERT INTO questions (question_id, subject_id, grade, lesson_id, question_text, question_type, options, correct_answer, explanation)
SELECT md5('question|'||v.grade||'|'||v.subj||'|'||v.ch||'|'||v.ls||'|'||v.qn)::uuid, v.subj, v.grade,
       md5('lesson|'||v.grade||'|'||v.subj||'|'||v.ch||'|'||v.ls)::uuid,
       v.question, 'mcq', v.options::jsonb, v.answer, v.explanation
FROM (VALUES
('Kindergarten', 'english', 1, 1, 1, 'Which letter comes first in the alphabet?', '["A", "B", "C", "D"]', 'A', 'A is the first letter.'),
('Kindergarten', 'english', 1, 1, 2, 'Which word starts with the letter B?', '["Ball", "Cat", "Dog", "Apple"]', 'Ball', 'Ball starts with B.'),
('Kindergarten', 'english', 1, 1, 3, 'Which word starts with the letter A?', '["Apple", "Egg", "Dog", "Cat"]', 'Apple', 'Apple starts with A.'),
('Kindergarten', 'english', 1, 2, 1, 'Which word starts with the letter F?', '["Fish", "Hat", "Jam", "Dog"]', 'Fish', 'Fish starts with F.'),
('Kindergarten', 'english', 1, 2, 2, 'Which word starts with the letter J?', '["Jam", "Fish", "Ice", "Goat"]', 'Jam', 'Jam starts with J.'),
('Kindergarten', 'english', 1, 2, 3, 'Which letter comes after G?', '["F", "H", "I", "J"]', 'H', 'H comes after G.'),
('Kindergarten', 'math', 1, 1, 1, 'What number comes after 5?', '["4", "6", "7", "3"]', '6', '6 comes after 5.'),
('Kindergarten', 'math', 1, 1, 2, 'How many fingers do you have on two hands?', '["5", "8", "10", "12"]', '10', 'Two hands have 10 fingers.'),
('Kindergarten', 'math', 1, 1, 3, 'Which number is bigger, 4 or 9?', '["4", "9", "2", "1"]', '9', '9 is bigger than 4.'),
('Kindergarten', 'math', 1, 2, 1, 'Which shape is round like a ball?', '["Circle", "Square", "Triangle", "Rectangle"]', 'Circle', 'A circle is round.'),
('Kindergarten', 'math', 1, 2, 2, 'How many sides does a triangle have?', '["2", "3", "4", "5"]', '3', 'A triangle has 3 sides.'),
('Kindergarten', 'math', 1, 2, 3, 'How many sides does a square have?', '["3", "4", "5", "6"]', '4', 'A square has 4 sides.'),
('Kindergarten', 'arts', 1, 1, 1, 'What color is the sky on a sunny day?', '["Blue", "Black", "Pink", "Brown"]', 'Blue', 'The sunny sky is blue.'),
('Kindergarten', 'arts', 1, 1, 2, 'What color is a ripe banana?', '["Yellow", "Purple", "Blue", "Grey"]', 'Yellow', 'A ripe banana is yellow.'),
('Kindergarten', 'arts', 1, 1, 3, 'What color do we get by mixing blue and yellow?', '["Green", "Red", "Black", "White"]', 'Green', 'Blue and yellow make green.'),
('Kindergarten', 'arts', 1, 2, 1, 'What shape can you draw to make the sun?', '["Circle", "Square", "Triangle", "Star"]', 'Circle', 'The sun looks round, so we draw a circle.'),
('Kindergarten', 'arts', 1, 2, 2, 'What do we need to draw a picture?', '["Paper and crayons", "A spoon", "A shoe", "A cup"]', 'Paper and crayons', 'We draw with crayons on paper.'),
('Kindergarten', 'arts', 1, 2, 3, 'Which line is curvy?', '["A wavy line", "A straight line", "A dot", "A corner"]', 'A wavy line', 'A wavy line goes up and down.'),
('Grade 1', 'english', 1, 1, 1, 'Which word is a noun?', '["dog", "run", "jump", "quick"]', 'dog', 'Dog names an animal, so it is a noun.'),
('Grade 1', 'english', 1, 1, 2, 'Which word names a place?', '["school", "red", "eat", "fast"]', 'school', 'School is a place.'),
('Grade 1', 'english', 1, 1, 3, 'Which word names a person?', '["teacher", "table", "happy", "sing"]', 'teacher', 'Teacher names a person.'),
('Grade 1', 'english', 1, 2, 1, 'Which one is a full sentence?', '["The cat sleeps.", "The big", "Under the", "Runs fast the"]', 'The cat sleeps.', 'It tells a full idea.'),
('Grade 1', 'english', 1, 2, 2, 'A sentence starts with a...', '["Capital letter", "Number", "Small dot", "Comma"]', 'Capital letter', 'Sentences start with a capital letter.'),
('Grade 1', 'english', 1, 2, 3, 'A sentence usually ends with a...', '["Full stop", "Capital letter", "Space", "Star"]', 'Full stop', 'We end a sentence with a full stop.'),
('Grade 1', 'english', 2, 1, 1, 'What is the opposite of big?', '["small", "tall", "wide", "long"]', 'small', 'Small is the opposite of big.'),
('Grade 1', 'english', 2, 1, 2, 'What is the opposite of up?', '["down", "over", "high", "top"]', 'down', 'Down is the opposite of up.'),
('Grade 1', 'english', 2, 1, 3, 'What is the opposite of day?', '["night", "noon", "sun", "morning"]', 'night', 'Night is the opposite of day.'),
('Grade 1', 'english', 2, 2, 1, 'Which word rhymes with cat?', '["hat", "dog", "cup", "sun"]', 'hat', 'Cat and hat end with the same sound.'),
('Grade 1', 'english', 2, 2, 2, 'Which word rhymes with sun?', '["run", "moon", "star", "tree"]', 'run', 'Sun and run rhyme.'),
('Grade 1', 'english', 2, 2, 3, 'Which word rhymes with bee?', '["tree", "bird", "fish", "cake"]', 'tree', 'Bee and tree rhyme.'),
('Grade 1', 'math', 1, 1, 1, 'What number comes after 12?', '["11", "13", "14", "10"]', '13', '13 comes after 12.'),
('Grade 1', 'math', 1, 1, 2, 'What number comes before 20?', '["19", "21", "18", "10"]', '19', '19 comes just before 20.'),
('Grade 1', 'math', 1, 1, 3, 'Which number is the smallest?', '["15", "11", "18", "14"]', '11', '11 is the smallest.'),
('Grade 1', 'math', 1, 2, 1, 'What is 2 + 3?', '["4", "5", "6", "7"]', '5', '2 plus 3 equals 5.'),
('Grade 1', 'math', 1, 2, 2, 'What is 4 + 4?', '["6", "7", "8", "9"]', '8', '4 plus 4 equals 8.'),
('Grade 1', 'math', 1, 2, 3, 'What is 7 + 3?', '["9", "10", "11", "12"]', '10', '7 plus 3 equals 10.'),
('Grade 1', 'math', 2, 1, 1, 'How many sides does a triangle have?', '["2", "3", "4", "5"]', '3', 'A triangle has 3 sides.'),
('Grade 1', 'math', 2, 1, 2, 'Which shape has 4 equal sides?', '["Square", "Circle", "Triangle", "Oval"]', 'Square', 'A square has 4 equal sides.'),
('Grade 1', 'math', 2, 1, 3, 'Which shape has no corners?', '["Circle", "Square", "Triangle", "Rectangle"]', 'Circle', 'A circle is round and has no corners.'),
('Grade 1', 'math', 2, 2, 1, 'Which is longer?', '["A bus", "A pencil", "A coin", "A button"]', 'A bus', 'A bus is much longer.'),
('Grade 1', 'math', 2, 2, 2, 'Which is shorter, a giraffe or a mouse?', '["A mouse", "A giraffe", "Both are same", "A tree"]', 'A mouse', 'A mouse is shorter.'),
('Grade 1', 'math', 2, 2, 3, 'What can we use to measure length?', '["Ruler", "Spoon", "Clock", "Cup"]', 'Ruler', 'A ruler measures length.'),
('Grade 1', 'arts', 1, 1, 1, 'Which is a primary color?', '["Red", "Green", "Orange", "Purple"]', 'Red', 'Red is a primary color.'),
('Grade 1', 'arts', 1, 1, 2, 'How many primary colors are there?', '["2", "3", "4", "5"]', '3', 'There are 3 primary colors.'),
('Grade 1', 'arts', 1, 1, 3, 'Which one is NOT a primary color?', '["Red", "Blue", "Yellow", "Green"]', 'Green', 'Green is made by mixing blue and yellow.'),
('Grade 1', 'arts', 1, 2, 1, 'What do red and yellow make?', '["Orange", "Green", "Purple", "Brown"]', 'Orange', 'Red and yellow make orange.'),
('Grade 1', 'arts', 1, 2, 2, 'What do blue and red make?', '["Purple", "Green", "Orange", "Pink"]', 'Purple', 'Blue and red make purple.'),
('Grade 1', 'arts', 1, 2, 3, 'What do blue and yellow make?', '["Green", "Orange", "Purple", "Grey"]', 'Green', 'Blue and yellow make green.'),
('Grade 1', 'arts', 2, 1, 1, 'What comes next: red, blue, red, blue, ...?', '["red", "green", "yellow", "black"]', 'red', 'The pattern repeats, so red comes next.'),
('Grade 1', 'arts', 2, 1, 2, 'A pattern is something that...', '["Repeats", "Never changes", "Is always big", "Is always red"]', 'Repeats', 'A pattern repeats.'),
('Grade 1', 'arts', 2, 1, 3, 'Which one is a pattern?', '["Circle, square, circle, square", "Square, star, moon, sun", "Dog, hat, tree, cup", "Red, one, big, up"]', 'Circle, square, circle, square', 'It repeats the same two shapes.'),
('Grade 1', 'arts', 2, 2, 1, 'What do we use to cut paper safely?', '["Safety scissors", "Fork", "Spoon", "Hammer"]', 'Safety scissors', 'Safety scissors are made for children.'),
('Grade 1', 'arts', 2, 2, 2, 'What do we use to stick paper together?', '["Glue", "Water", "Sand", "Salt"]', 'Glue', 'Glue sticks paper.'),
('Grade 1', 'arts', 2, 2, 3, 'Folding paper into a bird is called...', '["Origami", "Cooking", "Running", "Singing"]', 'Origami', 'Paper folding art is origami.')
) AS v(grade, subj, ch, ls, qn, question, options, answer, explanation)
ON CONFLICT DO NOTHING;

-- 6. Starting difficulty: 1st question easy, 2nd medium, 3rd harder
INSERT INTO question_elo (question_id, rating)
SELECT q.question_id,
       CASE ROW_NUMBER() OVER (PARTITION BY q.lesson_id ORDER BY q.question_id) WHEN 1 THEN 1000 WHEN 2 THEN 1200 ELSE 1400 END
FROM questions q
WHERE q.grade IN ('Kindergarten','Grade 1')
  AND q.lesson_id IS NOT NULL
ON CONFLICT (question_id) DO NOTHING;

COMMIT;
