--
-- PostgreSQL database dump
--

\restrict rvR6tOJwqyxNKfJIQLgG5PqKTcrgGdlAbWKXOwyl8RcCDykwYHvohE0FcFFh3nH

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
-- Name: assessment_type; Type: TYPE; Schema: public; Owner: postgres
--

CREATE TYPE public.assessment_type AS ENUM (
    'quiz',
    'flashcard',
    'assignment',
    'practice_test'
);


ALTER TYPE public.assessment_type OWNER TO postgres;

--
-- Name: profile_type; Type: TYPE; Schema: public; Owner: postgres
--

CREATE TYPE public.profile_type AS ENUM (
    'blind',
    'deaf',
    'mute',
    'color_blind',
    'autistic',
    'adhd'
);


ALTER TYPE public.profile_type OWNER TO postgres;

--
-- Name: progress_status; Type: TYPE; Schema: public; Owner: postgres
--

CREATE TYPE public.progress_status AS ENUM (
    'not_started',
    'in_progress',
    'completed'
);


ALTER TYPE public.progress_status OWNER TO postgres;

--
-- Name: user_role; Type: TYPE; Schema: public; Owner: postgres
--

CREATE TYPE public.user_role AS ENUM (
    'admin',
    'learner',
    'parent',
    'teacher'
);


ALTER TYPE public.user_role OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: accessibility_profiles; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.accessibility_profiles (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    learner_id uuid NOT NULL,
    profile_type character varying(30) NOT NULL
);


ALTER TABLE public.accessibility_profiles OWNER TO postgres;

--
-- Name: adaptations; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.adaptations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    lesson_id uuid NOT NULL,
    profile_type character varying(30) NOT NULL,
    content text
);


ALTER TABLE public.adaptations OWNER TO postgres;

--
-- Name: admins; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.admins (
    user_id uuid NOT NULL
);


ALTER TABLE public.admins OWNER TO postgres;

--
-- Name: ai_chats; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.ai_chats (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    learner_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.ai_chats OWNER TO postgres;

--
-- Name: assessments; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.assessments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    lesson_id uuid NOT NULL,
    title character varying(200) NOT NULL,
    type public.assessment_type NOT NULL,
    difficulty real DEFAULT 1000 NOT NULL
);


ALTER TABLE public.assessments OWNER TO postgres;

--
-- Name: chapters; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.chapters (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    topic_id uuid NOT NULL,
    title character varying(200) NOT NULL
);


ALTER TABLE public.chapters OWNER TO postgres;

--
-- Name: courses; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.courses (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    admin_id uuid,
    title character varying(200) NOT NULL
);


ALTER TABLE public.courses OWNER TO postgres;

--
-- Name: enrollments; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.enrollments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    learner_id uuid NOT NULL,
    course_id uuid NOT NULL
);


ALTER TABLE public.enrollments OWNER TO postgres;

--
-- Name: learner_elo; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.learner_elo (
    learner_id uuid NOT NULL,
    subject_id character varying(30) NOT NULL,
    rating numeric(8,2) DEFAULT 1200 NOT NULL,
    total_attempts integer DEFAULT 0 NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.learner_elo OWNER TO postgres;

--
-- Name: learner_preferences; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.learner_preferences (
    learner_id uuid NOT NULL,
    text_size character varying(20) DEFAULT 'Medium'::character varying NOT NULL,
    contrast character varying(20) DEFAULT 'Normal'::character varying NOT NULL,
    narration boolean DEFAULT false NOT NULL,
    captions character varying(20) DEFAULT 'With sound'::character varying NOT NULL,
    sign_language character varying(20) DEFAULT 'Off'::character varying NOT NULL,
    reduced_motion boolean DEFAULT false NOT NULL,
    pace character varying(20) DEFAULT 'Normal'::character varying NOT NULL,
    simplified character varying(20) DEFAULT 'Off'::character varying NOT NULL,
    focus_timer character varying(20) DEFAULT 'Off'::character varying NOT NULL
);


ALTER TABLE public.learner_preferences OWNER TO postgres;

--
-- Name: learner_subjects; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.learner_subjects (
    learner_id uuid NOT NULL,
    subject_id character varying(30) NOT NULL
);


ALTER TABLE public.learner_subjects OWNER TO postgres;

--
-- Name: learners; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.learners (
    user_id uuid NOT NULL,
    nickname character varying(60),
    age integer,
    grade character varying(30),
    avatar_path character varying(200),
    learner_type character varying(30)
);


ALTER TABLE public.learners OWNER TO postgres;

--
-- Name: lessons; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.lessons (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    chapter_id uuid NOT NULL,
    title character varying(200) NOT NULL,
    canonical_content text
);


ALTER TABLE public.lessons OWNER TO postgres;

--
-- Name: parents; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.parents (
    user_id uuid NOT NULL,
    learner_id uuid
);


ALTER TABLE public.parents OWNER TO postgres;

--
-- Name: progress; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.progress (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    learner_id uuid NOT NULL,
    lesson_id uuid NOT NULL,
    status public.progress_status DEFAULT 'not_started'::public.progress_status NOT NULL,
    score real
);


ALTER TABLE public.progress OWNER TO postgres;

--
-- Name: question_elo; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.question_elo (
    question_id uuid NOT NULL,
    rating numeric(8,2) DEFAULT 1200 NOT NULL,
    total_attempts integer DEFAULT 0 NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.question_elo OWNER TO postgres;

--
-- Name: questions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.questions (
    question_id uuid DEFAULT gen_random_uuid() NOT NULL,
    subject_id character varying(30) NOT NULL,
    grade character varying(30) NOT NULL,
    question_text text NOT NULL,
    question_type character varying(20) DEFAULT 'mcq'::character varying NOT NULL,
    options jsonb DEFAULT '[]'::jsonb NOT NULL,
    correct_answer text NOT NULL,
    explanation text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.questions OWNER TO postgres;

--
-- Name: quiz_attempts; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.quiz_attempts (
    attempt_id uuid DEFAULT gen_random_uuid() NOT NULL,
    learner_id uuid NOT NULL,
    question_id uuid NOT NULL,
    selected_answer text,
    is_correct boolean NOT NULL,
    response_time_seconds integer,
    predicted_probability numeric(6,5),
    learner_elo_before numeric(8,2),
    question_elo_before numeric(8,2),
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT quiz_attempts_response_time_seconds_check CHECK ((response_time_seconds >= 0))
);


ALTER TABLE public.quiz_attempts OWNER TO postgres;

--
-- Name: subjects; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.subjects (
    subject_id character varying(30) NOT NULL,
    subject_name character varying(100) NOT NULL
);


ALTER TABLE public.subjects OWNER TO postgres;

--
-- Name: teachers; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.teachers (
    user_id uuid NOT NULL,
    learner_id uuid
);


ALTER TABLE public.teachers OWNER TO postgres;

--
-- Name: topics; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.topics (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    course_id uuid NOT NULL,
    title character varying(200) NOT NULL
);


ALTER TABLE public.topics OWNER TO postgres;

--
-- Name: users; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.users (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name character varying(150) NOT NULL,
    email character varying(255) NOT NULL,
    password_hash text,
    role public.user_role NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    firebase_uid character varying(128)
);


ALTER TABLE public.users OWNER TO postgres;

--
-- Name: accessibility_profiles accessibility_profiles_learner_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.accessibility_profiles
    ADD CONSTRAINT accessibility_profiles_learner_id_key UNIQUE (learner_id);


--
-- Name: accessibility_profiles accessibility_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.accessibility_profiles
    ADD CONSTRAINT accessibility_profiles_pkey PRIMARY KEY (id);


--
-- Name: adaptations adaptations_lesson_id_profile_type_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.adaptations
    ADD CONSTRAINT adaptations_lesson_id_profile_type_key UNIQUE (lesson_id, profile_type);


--
-- Name: adaptations adaptations_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.adaptations
    ADD CONSTRAINT adaptations_pkey PRIMARY KEY (id);


--
-- Name: admins admins_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.admins
    ADD CONSTRAINT admins_pkey PRIMARY KEY (user_id);


--
-- Name: ai_chats ai_chats_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ai_chats
    ADD CONSTRAINT ai_chats_pkey PRIMARY KEY (id);


--
-- Name: assessments assessments_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.assessments
    ADD CONSTRAINT assessments_pkey PRIMARY KEY (id);


--
-- Name: chapters chapters_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.chapters
    ADD CONSTRAINT chapters_pkey PRIMARY KEY (id);


--
-- Name: courses courses_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.courses
    ADD CONSTRAINT courses_pkey PRIMARY KEY (id);


--
-- Name: enrollments enrollments_learner_id_course_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.enrollments
    ADD CONSTRAINT enrollments_learner_id_course_id_key UNIQUE (learner_id, course_id);


--
-- Name: enrollments enrollments_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.enrollments
    ADD CONSTRAINT enrollments_pkey PRIMARY KEY (id);


--
-- Name: learner_elo learner_elo_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.learner_elo
    ADD CONSTRAINT learner_elo_pkey PRIMARY KEY (learner_id, subject_id);


--
-- Name: learner_preferences learner_preferences_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.learner_preferences
    ADD CONSTRAINT learner_preferences_pkey PRIMARY KEY (learner_id);


--
-- Name: learner_subjects learner_subjects_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.learner_subjects
    ADD CONSTRAINT learner_subjects_pkey PRIMARY KEY (learner_id, subject_id);


--
-- Name: learners learners_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.learners
    ADD CONSTRAINT learners_pkey PRIMARY KEY (user_id);


--
-- Name: lessons lessons_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lessons
    ADD CONSTRAINT lessons_pkey PRIMARY KEY (id);


--
-- Name: parents parents_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.parents
    ADD CONSTRAINT parents_pkey PRIMARY KEY (user_id);


--
-- Name: progress progress_learner_id_lesson_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.progress
    ADD CONSTRAINT progress_learner_id_lesson_id_key UNIQUE (learner_id, lesson_id);


--
-- Name: progress progress_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.progress
    ADD CONSTRAINT progress_pkey PRIMARY KEY (id);


--
-- Name: question_elo question_elo_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.question_elo
    ADD CONSTRAINT question_elo_pkey PRIMARY KEY (question_id);


--
-- Name: questions questions_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.questions
    ADD CONSTRAINT questions_pkey PRIMARY KEY (question_id);


--
-- Name: quiz_attempts quiz_attempts_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.quiz_attempts
    ADD CONSTRAINT quiz_attempts_pkey PRIMARY KEY (attempt_id);


--
-- Name: subjects subjects_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.subjects
    ADD CONSTRAINT subjects_pkey PRIMARY KEY (subject_id);


--
-- Name: subjects subjects_subject_name_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.subjects
    ADD CONSTRAINT subjects_subject_name_key UNIQUE (subject_name);


--
-- Name: teachers teachers_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.teachers
    ADD CONSTRAINT teachers_pkey PRIMARY KEY (user_id);


--
-- Name: topics topics_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.topics
    ADD CONSTRAINT topics_pkey PRIMARY KEY (id);


--
-- Name: users users_email_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_email_key UNIQUE (email);


--
-- Name: users users_firebase_uid_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_firebase_uid_key UNIQUE (firebase_uid);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: idx_attempts_learner; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_attempts_learner ON public.quiz_attempts USING btree (learner_id, created_at);


--
-- Name: idx_attempts_question; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_attempts_question ON public.quiz_attempts USING btree (question_id);


--
-- Name: accessibility_profiles accessibility_profiles_learner_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.accessibility_profiles
    ADD CONSTRAINT accessibility_profiles_learner_id_fkey FOREIGN KEY (learner_id) REFERENCES public.learners(user_id) ON DELETE CASCADE;


--
-- Name: adaptations adaptations_lesson_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.adaptations
    ADD CONSTRAINT adaptations_lesson_id_fkey FOREIGN KEY (lesson_id) REFERENCES public.lessons(id) ON DELETE CASCADE;


--
-- Name: admins admins_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.admins
    ADD CONSTRAINT admins_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: ai_chats ai_chats_learner_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ai_chats
    ADD CONSTRAINT ai_chats_learner_id_fkey FOREIGN KEY (learner_id) REFERENCES public.learners(user_id) ON DELETE CASCADE;


--
-- Name: assessments assessments_lesson_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.assessments
    ADD CONSTRAINT assessments_lesson_id_fkey FOREIGN KEY (lesson_id) REFERENCES public.lessons(id) ON DELETE CASCADE;


--
-- Name: chapters chapters_topic_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.chapters
    ADD CONSTRAINT chapters_topic_id_fkey FOREIGN KEY (topic_id) REFERENCES public.topics(id) ON DELETE CASCADE;


--
-- Name: courses courses_admin_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.courses
    ADD CONSTRAINT courses_admin_id_fkey FOREIGN KEY (admin_id) REFERENCES public.admins(user_id) ON DELETE SET NULL;


--
-- Name: enrollments enrollments_course_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.enrollments
    ADD CONSTRAINT enrollments_course_id_fkey FOREIGN KEY (course_id) REFERENCES public.courses(id) ON DELETE CASCADE;


--
-- Name: enrollments enrollments_learner_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.enrollments
    ADD CONSTRAINT enrollments_learner_id_fkey FOREIGN KEY (learner_id) REFERENCES public.learners(user_id) ON DELETE CASCADE;


--
-- Name: learner_elo learner_elo_learner_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.learner_elo
    ADD CONSTRAINT learner_elo_learner_id_fkey FOREIGN KEY (learner_id) REFERENCES public.learners(user_id) ON DELETE CASCADE;


--
-- Name: learner_elo learner_elo_subject_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.learner_elo
    ADD CONSTRAINT learner_elo_subject_id_fkey FOREIGN KEY (subject_id) REFERENCES public.subjects(subject_id);


--
-- Name: learner_preferences learner_preferences_learner_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.learner_preferences
    ADD CONSTRAINT learner_preferences_learner_id_fkey FOREIGN KEY (learner_id) REFERENCES public.learners(user_id) ON DELETE CASCADE;


--
-- Name: learner_subjects learner_subjects_learner_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.learner_subjects
    ADD CONSTRAINT learner_subjects_learner_id_fkey FOREIGN KEY (learner_id) REFERENCES public.learners(user_id) ON DELETE CASCADE;


--
-- Name: learner_subjects learner_subjects_subject_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.learner_subjects
    ADD CONSTRAINT learner_subjects_subject_id_fkey FOREIGN KEY (subject_id) REFERENCES public.subjects(subject_id) NOT VALID;


--
-- Name: learners learners_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.learners
    ADD CONSTRAINT learners_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: lessons lessons_chapter_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lessons
    ADD CONSTRAINT lessons_chapter_id_fkey FOREIGN KEY (chapter_id) REFERENCES public.chapters(id) ON DELETE CASCADE;


--
-- Name: parents parents_learner_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.parents
    ADD CONSTRAINT parents_learner_id_fkey FOREIGN KEY (learner_id) REFERENCES public.learners(user_id) ON DELETE SET NULL;


--
-- Name: parents parents_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.parents
    ADD CONSTRAINT parents_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: progress progress_learner_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.progress
    ADD CONSTRAINT progress_learner_id_fkey FOREIGN KEY (learner_id) REFERENCES public.learners(user_id) ON DELETE CASCADE;


--
-- Name: progress progress_lesson_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.progress
    ADD CONSTRAINT progress_lesson_id_fkey FOREIGN KEY (lesson_id) REFERENCES public.lessons(id) ON DELETE CASCADE;


--
-- Name: question_elo question_elo_question_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.question_elo
    ADD CONSTRAINT question_elo_question_id_fkey FOREIGN KEY (question_id) REFERENCES public.questions(question_id) ON DELETE CASCADE;


--
-- Name: questions questions_subject_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.questions
    ADD CONSTRAINT questions_subject_id_fkey FOREIGN KEY (subject_id) REFERENCES public.subjects(subject_id);


--
-- Name: quiz_attempts quiz_attempts_learner_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.quiz_attempts
    ADD CONSTRAINT quiz_attempts_learner_id_fkey FOREIGN KEY (learner_id) REFERENCES public.learners(user_id) ON DELETE CASCADE;


--
-- Name: quiz_attempts quiz_attempts_question_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.quiz_attempts
    ADD CONSTRAINT quiz_attempts_question_id_fkey FOREIGN KEY (question_id) REFERENCES public.questions(question_id) ON DELETE CASCADE;


--
-- Name: teachers teachers_learner_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.teachers
    ADD CONSTRAINT teachers_learner_id_fkey FOREIGN KEY (learner_id) REFERENCES public.learners(user_id) ON DELETE SET NULL;


--
-- Name: teachers teachers_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.teachers
    ADD CONSTRAINT teachers_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: topics topics_course_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.topics
    ADD CONSTRAINT topics_course_id_fkey FOREIGN KEY (course_id) REFERENCES public.courses(id) ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--

\unrestrict rvR6tOJwqyxNKfJIQLgG5PqKTcrgGdlAbWKXOwyl8RcCDykwYHvohE0FcFFh3nH

