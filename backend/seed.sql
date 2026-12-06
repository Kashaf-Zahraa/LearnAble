--
-- PostgreSQL database dump
--

\restrict n522Ihfb5gbBd4WwXfckzVpfuG7HqzPfOMOOYgmvpokoGFqIbcIpIlh9IuKQS7j

-- Dumped from database version 19.0
-- Dumped by pg_dump version 19.0

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Data for Name: subjects; Type: TABLE DATA; Schema: public; Owner: postgres
--

INSERT INTO public.subjects (subject_id, subject_name) VALUES ('math', 'Mathematics');
INSERT INTO public.subjects (subject_id, subject_name) VALUES ('science', 'Science');
INSERT INTO public.subjects (subject_id, subject_name) VALUES ('english', 'English');
INSERT INTO public.subjects (subject_id, subject_name) VALUES ('social', 'Social Studies');
INSERT INTO public.subjects (subject_id, subject_name) VALUES ('computing', 'Computing');
INSERT INTO public.subjects (subject_id, subject_name) VALUES ('arts', 'Creative Arts');


--
-- Data for Name: questions; Type: TABLE DATA; Schema: public; Owner: postgres
--

INSERT INTO public.questions (question_id, subject_id, grade, question_text, question_type, options, correct_answer, explanation, is_active, created_at) VALUES ('51e8ab17-db4d-4319-b528-5582f1c48da2', 'math', 'Grade 4', 'What is 7 x 8?', 'mcq', '["54", "56", "63", "64"]', '56', '7 times 8 equals 56.', true, '2026-12-03 03:08:56.618603+05');
INSERT INTO public.questions (question_id, subject_id, grade, question_text, question_type, options, correct_answer, explanation, is_active, created_at) VALUES ('fe4a2ee9-2015-4d7d-be50-4248817f6d6c', 'math', 'Grade 4', 'What is 144 / 12?', 'mcq', '["10", "11", "12", "14"]', '12', '12 times 12 equals 144.', true, '2026-12-03 03:08:56.618603+05');
INSERT INTO public.questions (question_id, subject_id, grade, question_text, question_type, options, correct_answer, explanation, is_active, created_at) VALUES ('43fdb1b0-7a1a-4b33-9669-7f9fb77000f5', 'math', 'Grade 4', 'Which fraction is equal to one half?', 'mcq', '["1/3", "2/4", "3/5", "2/3"]', '2/4', '2/4 simplifies to 1/2.', true, '2026-12-03 03:08:56.618603+05');
INSERT INTO public.questions (question_id, subject_id, grade, question_text, question_type, options, correct_answer, explanation, is_active, created_at) VALUES ('06ce6c29-cfc2-413f-b20a-d0e3d3487354', 'math', 'Grade 4', 'What is 25 + 38?', 'mcq', '["53", "63", "73", "62"]', '63', '25 plus 38 equals 63.', true, '2026-12-03 03:08:56.618603+05');
INSERT INTO public.questions (question_id, subject_id, grade, question_text, question_type, options, correct_answer, explanation, is_active, created_at) VALUES ('34cfe5e4-d69a-41f0-ba40-d1c1036da28f', 'science', 'Grade 4', 'Which planet do we live on?', 'mcq', '["Mars", "Venus", "Earth", "Jupiter"]', 'Earth', 'We live on planet Earth.', true, '2026-12-03 03:08:56.618603+05');
INSERT INTO public.questions (question_id, subject_id, grade, question_text, question_type, options, correct_answer, explanation, is_active, created_at) VALUES ('553de024-7c42-4da1-853e-5db996c6a9db', 'science', 'Grade 4', 'What do plants need to make food?', 'mcq', '["Sunlight", "Plastic", "Sand", "Metal"]', 'Sunlight', 'Plants use sunlight, water and air.', true, '2026-12-03 03:08:56.618603+05');
INSERT INTO public.questions (question_id, subject_id, grade, question_text, question_type, options, correct_answer, explanation, is_active, created_at) VALUES ('46f67779-8db3-4e94-be76-f2884e31fde5', 'science', 'Grade 4', 'Water turns into ice when it is...', 'mcq', '["heated", "frozen", "stirred", "painted"]', 'frozen', 'Cold temperature freezes water.', true, '2026-12-03 03:08:56.618603+05');
INSERT INTO public.questions (question_id, subject_id, grade, question_text, question_type, options, correct_answer, explanation, is_active, created_at) VALUES ('d5fa763a-0997-4faf-99f3-76f59afbef84', 'english', 'Grade 4', 'Which word is a noun?', 'mcq', '["run", "happy", "table", "quickly"]', 'table', 'A noun names a thing.', true, '2026-12-03 03:08:56.618603+05');
INSERT INTO public.questions (question_id, subject_id, grade, question_text, question_type, options, correct_answer, explanation, is_active, created_at) VALUES ('cd8c078f-9c95-4459-ac7a-4d985e90ddee', 'english', 'Grade 4', 'Choose the opposite of "hot".', 'mcq', '["warm", "cold", "spicy", "sunny"]', 'cold', 'Cold is the opposite of hot.', true, '2026-12-03 03:08:56.618603+05');


--
-- PostgreSQL database dump complete
--

\unrestrict n522Ihfb5gbBd4WwXfckzVpfuG7HqzPfOMOOYgmvpokoGFqIbcIpIlh9IuKQS7j

