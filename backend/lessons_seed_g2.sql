-- LearnAble: Grade 2 content (English, Math, Social Studies, Creative Arts).
-- Repeat-safe: fixed IDs from md5(natural key) + ON CONFLICT DO NOTHING. Only ADDS rows.
-- Run AFTER 002_grade_subjects.sql.
BEGIN;

-- 1. Courses (one per grade + subject)
INSERT INTO courses (id, subject_id, grade, title)
SELECT md5('course|'||v.grade||'|'||v.subj)::uuid, v.subj, v.grade, v.title
FROM (VALUES
('Grade 2', 'english', 'Grade 2 English'),
('Grade 2', 'math', 'Grade 2 Math'),
('Grade 2', 'social', 'Grade 2 Social Studies'),
('Grade 2', 'arts', 'Grade 2 Creative Arts')
) AS v(grade, subj, title)
ON CONFLICT DO NOTHING;

-- 2. Topics (one per course)
INSERT INTO topics (id, course_id, title)
SELECT md5('topic|'||v.grade||'|'||v.subj)::uuid, md5('course|'||v.grade||'|'||v.subj)::uuid, v.title
FROM (VALUES
('Grade 2', 'english', 'Grade 2 English'),
('Grade 2', 'math', 'Grade 2 Math'),
('Grade 2', 'social', 'Grade 2 Social Studies'),
('Grade 2', 'arts', 'Grade 2 Creative Arts')
) AS v(grade, subj, title)
ON CONFLICT DO NOTHING;

-- 3. Chapters
INSERT INTO chapters (id, topic_id, title, sort_order)
SELECT md5('chapter|'||v.grade||'|'||v.subj||'|'||v.ch)::uuid, md5('topic|'||v.grade||'|'||v.subj)::uuid, v.title, v.ch
FROM (VALUES
('Grade 2', 'english', 1, 'Grammar Basics'),
('Grade 2', 'english', 2, 'Reading and Writing'),
('Grade 2', 'math', 1, 'Numbers to 100'),
('Grade 2', 'math', 2, 'Time and Money'),
('Grade 2', 'social', 1, 'Family and Community'),
('Grade 2', 'social', 2, 'Places and Rules'),
('Grade 2', 'arts', 1, 'Color and Shapes'),
('Grade 2', 'arts', 2, 'Music and Craft')
) AS v(grade, subj, ch, title)
ON CONFLICT DO NOTHING;

-- 4. Lessons
INSERT INTO lessons (id, chapter_id, title, canonical_content, sort_order)
SELECT md5('lesson|'||v.grade||'|'||v.subj||'|'||v.ch||'|'||v.ls)::uuid, md5('chapter|'||v.grade||'|'||v.subj||'|'||v.ch)::uuid, v.title, v.content, v.ls
FROM (VALUES
('Grade 2', 'english', 1, 1, 'Verbs: Action Words', 'A verb is an action word. It tells what someone does. Run, jump, eat and read are verbs. In the sentence The boy kicks the ball, kicks is the verb.'),
('Grade 2', 'english', 1, 2, 'Adjectives: Describing Words', 'An adjective describes a noun. It tells us how something looks, feels or sounds. Big, red, soft and loud are adjectives. In the red apple, red is the adjective.'),
('Grade 2', 'english', 2, 1, 'Singular and Plural', 'Singular means one thing. Plural means more than one. We usually add s to make a plural. One cat, two cats. Some words change, like child and children.'),
('Grade 2', 'english', 2, 2, 'Story Parts', 'A story has a beginning, a middle and an end. The beginning tells who and where. The middle tells what happens. The end tells how the story finishes.'),
('Grade 2', 'math', 1, 1, 'Tens and Ones', 'Numbers have tens and ones. In 34, the 3 means 3 tens and the 4 means 4 ones. So 34 = 30 + 4.'),
('Grade 2', 'math', 1, 2, 'Adding and Subtracting', 'Adding makes a number bigger. Subtracting takes away. 12 + 5 = 17. 15 - 4 = 11.'),
('Grade 2', 'math', 2, 1, 'Telling Time', 'A clock has an hour hand and a minute hand. There are 60 minutes in 1 hour. There are 24 hours in one day. Half past means 30 minutes past the hour.'),
('Grade 2', 'math', 2, 2, 'Money', 'We use money to buy things. In Pakistan, we use rupees. 10 rupees and 10 rupees make 20 rupees. 5 rupees plus 5 rupees make 10 rupees.'),
('Grade 2', 'social', 1, 1, 'My Family', 'A family is a group of people who care for each other. A family can have a mother, a father, brothers, sisters and grandparents. Family members help each other at home.'),
('Grade 2', 'social', 1, 2, 'Helpers in Our Community', 'A community is a place where people live and work together. Doctors help sick people. Teachers help us learn. Police keep us safe. Farmers grow food.'),
('Grade 2', 'social', 2, 1, 'Maps', 'A map shows where places are. A map uses symbols. A compass shows north, south, east and west. The sun rises in the east.'),
('Grade 2', 'social', 2, 2, 'Rules and Safety', 'Rules keep us safe. We stop at a red light. We cross the road at the zebra crossing. We listen to our teachers. We wear a seat belt in a car.'),
('Grade 2', 'arts', 1, 1, 'Warm and Cool Colors', 'Red, orange and yellow are warm colors. They remind us of the sun and fire. Blue, green and purple are cool colors. They remind us of water and grass.'),
('Grade 2', 'arts', 1, 2, 'Lines and Textures', 'Lines can be straight, curved, zigzag or wavy. Texture is how something feels. A cotton ball feels soft. Sandpaper feels rough.'),
('Grade 2', 'arts', 2, 1, 'Rhythm and Beats', 'Music has a beat. A beat is like a heartbeat that repeats. We can clap, tap or stomp to show the beat. Fast beats feel lively. Slow beats feel calm.'),
('Grade 2', 'arts', 2, 2, 'Clay and Craft', 'Clay is soft and can be shaped. We can roll it, press it and pinch it to make things like pots and animals. When clay dries, it becomes hard.')
) AS v(grade, subj, ch, ls, title, content)
ON CONFLICT DO NOTHING;

-- 5. Questions (grade text must match learners.grade exactly)
INSERT INTO questions (question_id, subject_id, grade, lesson_id, question_text, question_type, options, correct_answer, explanation)
SELECT md5('question|'||v.grade||'|'||v.subj||'|'||v.ch||'|'||v.ls||'|'||v.qn)::uuid, v.subj, v.grade,
       md5('lesson|'||v.grade||'|'||v.subj||'|'||v.ch||'|'||v.ls)::uuid,
       v.question, 'mcq', v.options::jsonb, v.answer, v.explanation
FROM (VALUES
('Grade 2', 'english', 1, 1, 1, 'Which word is a verb?', '["jump", "table", "blue", "happy"]', 'jump', 'Jump is an action.'),
('Grade 2', 'english', 1, 1, 2, 'In ''The girl sings'', which word is the verb?', '["The", "girl", "sings", "song"]', 'sings', 'Sings tells what the girl does.'),
('Grade 2', 'english', 1, 1, 3, 'Which word shows an action?', '["eat", "book", "red", "chair"]', 'eat', 'Eat is an action word.'),
('Grade 2', 'english', 1, 2, 1, 'Which word is an adjective?', '["soft", "run", "apple", "jump"]', 'soft', 'Soft describes how something feels.'),
('Grade 2', 'english', 1, 2, 2, 'In ''a tall tree'', which word describes the tree?', '["a", "tall", "tree", "the"]', 'tall', 'Tall describes the tree.'),
('Grade 2', 'english', 1, 2, 3, 'Which word describes a lemon?', '["sour", "sing", "chair", "fast"]', 'sour', 'Sour tells how a lemon tastes.'),
('Grade 2', 'english', 2, 1, 1, 'What is the plural of cat?', '["cats", "cat", "cates", "catt"]', 'cats', 'We add s to cat.'),
('Grade 2', 'english', 2, 1, 2, 'What is the plural of child?', '["children", "childs", "childes", "childrens"]', 'children', 'Child changes to children.'),
('Grade 2', 'english', 2, 1, 3, 'Which word is singular?', '["dog", "dogs", "books", "pens"]', 'dog', 'Dog means only one.'),
('Grade 2', 'english', 2, 2, 1, 'Which part tells how the story finishes?', '["End", "Beginning", "Middle", "Title"]', 'End', 'The end finishes the story.'),
('Grade 2', 'english', 2, 2, 2, 'Which part tells who and where?', '["Beginning", "End", "Middle", "Page"]', 'Beginning', 'The beginning tells who and where.'),
('Grade 2', 'english', 2, 2, 3, 'How many main parts does a story have?', '["3", "1", "2", "5"]', '3', 'Beginning, middle and end.'),
('Grade 2', 'math', 1, 1, 1, 'In 52, how many tens are there?', '["5", "2", "7", "50"]', '5', '52 has 5 tens.'),
('Grade 2', 'math', 1, 1, 2, 'What is 40 + 6?', '["46", "64", "406", "10"]', '46', '40 plus 6 equals 46.'),
('Grade 2', 'math', 1, 1, 3, 'In 78, which digit is in the ones place?', '["8", "7", "78", "1"]', '8', 'The ones digit of 78 is 8.'),
('Grade 2', 'math', 1, 2, 1, 'What is 12 + 5?', '["16", "17", "18", "7"]', '17', '12 plus 5 equals 17.'),
('Grade 2', 'math', 1, 2, 2, 'What is 15 - 4?', '["10", "11", "12", "19"]', '11', '15 minus 4 equals 11.'),
('Grade 2', 'math', 1, 2, 3, 'What is 20 - 10?', '["5", "10", "15", "30"]', '10', '20 minus 10 equals 10.'),
('Grade 2', 'math', 2, 1, 1, 'How many minutes are in one hour?', '["60", "30", "100", "24"]', '60', 'One hour has 60 minutes.'),
('Grade 2', 'math', 2, 1, 2, 'How many hours are in one day?', '["24", "12", "60", "7"]', '24', 'One day has 24 hours.'),
('Grade 2', 'math', 2, 1, 3, 'Half past the hour means how many minutes?', '["30", "15", "45", "60"]', '30', 'Half past means 30 minutes.'),
('Grade 2', 'math', 2, 2, 1, 'What is 10 rupees + 10 rupees?', '["20 rupees", "10 rupees", "30 rupees", "15 rupees"]', '20 rupees', '10 plus 10 equals 20.'),
('Grade 2', 'math', 2, 2, 2, 'A pencil costs 5 rupees. What do two pencils cost?', '["10 rupees", "5 rupees", "15 rupees", "20 rupees"]', '10 rupees', '5 plus 5 equals 10.'),
('Grade 2', 'math', 2, 2, 3, 'We use money to...', '["buy things", "sleep", "draw", "run"]', 'buy things', 'Money is used to buy things.'),
('Grade 2', 'social', 1, 1, 1, 'A family is a group of people who...', '["care for each other", "never talk", "live in a zoo", "only play"]', 'care for each other', 'Family members care for each other.'),
('Grade 2', 'social', 1, 1, 2, 'Who is your mother''s mother?', '["Grandmother", "Sister", "Aunt", "Teacher"]', 'Grandmother', 'Your mother''s mother is your grandmother.'),
('Grade 2', 'social', 1, 1, 3, 'Family members should...', '["help each other", "fight", "hide", "shout"]', 'help each other', 'Family members help each other.'),
('Grade 2', 'social', 1, 2, 1, 'Who helps sick people?', '["Doctor", "Farmer", "Teacher", "Baker"]', 'Doctor', 'Doctors help sick people.'),
('Grade 2', 'social', 1, 2, 2, 'Who grows food?', '["Farmer", "Doctor", "Police officer", "Driver"]', 'Farmer', 'Farmers grow food.'),
('Grade 2', 'social', 1, 2, 3, 'Who keeps us safe?', '["Police officer", "Painter", "Singer", "Cook"]', 'Police officer', 'Police keep us safe.'),
('Grade 2', 'social', 2, 1, 1, 'What shows where places are?', '["Map", "Book", "Clock", "Toy"]', 'Map', 'A map shows where places are.'),
('Grade 2', 'social', 2, 1, 2, 'In which direction does the sun rise?', '["East", "West", "North", "South"]', 'East', 'The sun rises in the east.'),
('Grade 2', 'social', 2, 1, 3, 'How many main directions are there?', '["4", "2", "6", "8"]', '4', 'North, south, east and west.'),
('Grade 2', 'social', 2, 2, 1, 'What should we do at a red light?', '["Stop", "Go", "Run", "Jump"]', 'Stop', 'Red means stop.'),
('Grade 2', 'social', 2, 2, 2, 'Where should we cross the road?', '["Zebra crossing", "Anywhere", "Middle of road", "Behind a car"]', 'Zebra crossing', 'The zebra crossing is the safe place.'),
('Grade 2', 'social', 2, 2, 3, 'Why do we follow rules?', '["To stay safe", "To be late", "To be loud", "To break things"]', 'To stay safe', 'Rules keep us safe.'),
('Grade 2', 'arts', 1, 1, 1, 'Which is a warm color?', '["Red", "Blue", "Green", "Purple"]', 'Red', 'Red is a warm color.'),
('Grade 2', 'arts', 1, 1, 2, 'Which is a cool color?', '["Blue", "Orange", "Yellow", "Red"]', 'Blue', 'Blue is a cool color.'),
('Grade 2', 'arts', 1, 1, 3, 'Warm colors remind us of...', '["the sun and fire", "water and ice", "the night", "the rain"]', 'the sun and fire', 'Warm colors remind us of the sun and fire.'),
('Grade 2', 'arts', 1, 2, 1, 'Which line goes up and down in sharp points?', '["Zigzag", "Straight", "Dot", "Circle"]', 'Zigzag', 'A zigzag line has sharp points.'),
('Grade 2', 'arts', 1, 2, 2, 'How does sandpaper feel?', '["Rough", "Soft", "Wet", "Hot"]', 'Rough', 'Sandpaper feels rough.'),
('Grade 2', 'arts', 1, 2, 3, 'Texture is how something...', '["feels", "tastes", "sounds", "smells"]', 'feels', 'Texture is how something feels.'),
('Grade 2', 'arts', 2, 1, 1, 'A beat is like a...', '["heartbeat", "color", "shape", "word"]', 'heartbeat', 'A beat repeats like a heartbeat.'),
('Grade 2', 'arts', 2, 1, 2, 'How can we show the beat?', '["Clap", "Sleep", "Read", "Paint"]', 'Clap', 'We can clap the beat.'),
('Grade 2', 'arts', 2, 1, 3, 'Slow beats feel...', '["calm", "lively", "angry", "loud"]', 'calm', 'Slow beats feel calm.'),
('Grade 2', 'arts', 2, 2, 1, 'Clay is...', '["soft and can be shaped", "hard like stone", "liquid like water", "light like air"]', 'soft and can be shaped', 'Clay is soft.'),
('Grade 2', 'arts', 2, 2, 2, 'What can we make from clay?', '["A pot", "A cloud", "A song", "The wind"]', 'A pot', 'We can shape a pot from clay.'),
('Grade 2', 'arts', 2, 2, 3, 'What happens when clay dries?', '["It becomes hard", "It melts", "It disappears", "It turns into water"]', 'It becomes hard', 'Dry clay becomes hard.')
) AS v(grade, subj, ch, ls, qn, question, options, answer, explanation)
ON CONFLICT DO NOTHING;

-- 6. Starting difficulty: 1st question easy, 2nd medium, 3rd harder
INSERT INTO question_elo (question_id, rating)
SELECT q.question_id,
       CASE ROW_NUMBER() OVER (PARTITION BY q.lesson_id ORDER BY q.question_id) WHEN 1 THEN 1000 WHEN 2 THEN 1200 ELSE 1400 END
FROM questions q
WHERE q.grade IN ('Grade 2')
  AND q.lesson_id IS NOT NULL
ON CONFLICT (question_id) DO NOTHING;

COMMIT;
