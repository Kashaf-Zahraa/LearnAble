import uuid
from sqlalchemy import Column, String, Text, Integer, Boolean, DateTime, ForeignKey, Enum, text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import declarative_base

Base = declarative_base()

user_role = Enum("admin", "learner", "parent", "teacher", name="user_role", create_type=False)


class User(Base):
    __tablename__ = "users"
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    name = Column(String(150), nullable=False)
    email = Column(String(255), unique=True, nullable=False)
    password_hash = Column(Text, nullable=True)
    firebase_uid = Column(String(128), unique=True)
    role = Column(user_role, nullable=False)
    created_at = Column(DateTime(timezone=True), server_default=text("now()"))


class Admin(Base):
    __tablename__ = "admins"
    user_id = Column(UUID(as_uuid=True), ForeignKey("users.id"), primary_key=True)


class Parent(Base):
    __tablename__ = "parents"
    user_id = Column(UUID(as_uuid=True), ForeignKey("users.id"), primary_key=True)


class Teacher(Base):
    __tablename__ = "teachers"
    user_id = Column(UUID(as_uuid=True), ForeignKey("users.id"), primary_key=True)


class Learner(Base):
    __tablename__ = "learners"
    user_id = Column(UUID(as_uuid=True), ForeignKey("users.id"), primary_key=True)
    nickname = Column(String(60))
    age = Column(Integer)
    grade = Column(String(30))
    avatar_path = Column(String(200))
    learner_type = Column(String(30))


class AccessibilityProfile(Base):
    __tablename__ = "accessibility_profiles"
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    learner_id = Column(UUID(as_uuid=True), ForeignKey("learners.user_id"), unique=True, nullable=False)
    profile_type = Column(String(30), nullable=False)


class LearnerPreferences(Base):
    __tablename__ = "learner_preferences"
    learner_id = Column(UUID(as_uuid=True), ForeignKey("learners.user_id"), primary_key=True)
    text_size = Column(String(20), nullable=False, default="Medium")
    contrast = Column(String(20), nullable=False, default="Normal")
    narration = Column(Boolean, nullable=False, default=False)
    captions = Column(String(20), nullable=False, default="With sound")
    sign_language = Column(String(20), nullable=False, default="Off")
    reduced_motion = Column(Boolean, nullable=False, default=False)
    pace = Column(String(20), nullable=False, default="Normal")
    simplified = Column(String(20), nullable=False, default="Off")
    focus_timer = Column(String(20), nullable=False, default="Off")


class LearnerSubject(Base):
    __tablename__ = "learner_subjects"
    learner_id = Column(UUID(as_uuid=True), ForeignKey("learners.user_id"), primary_key=True)
    subject_id = Column(String(30), primary_key=True)
