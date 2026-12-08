// Plain models matching the PostgreSQL column names (snake_case in JSON).
// Replace or merge with your existing models if you already have them.

class Lesson {
  const Lesson({required this.id, required this.title, required this.sections});

  final String id;
  final String title;
  final List<LessonSection> sections;

  factory Lesson.fromJson(Map<String, dynamic> j) => Lesson(
        id: j['id'].toString(),
        title: j['title'] as String,
        sections: (j['sections'] as List)
            .map((s) => LessonSection.fromJson(s as Map<String, dynamic>))
            .toList(),
      );
}

class LessonSection {
  const LessonSection({
    required this.id,
    required this.heading,
    required this.body,
    this.simplifiedBody,
    this.imageUrl,
    this.imageAltText,
    this.audioUrl,
    this.transcript,
  });

  final String id;
  final String heading;
  final String body;
  final String? simplifiedBody; // autistic / ADHD / any user who toggles it
  final String? imageUrl;
  final String? imageAltText; // blind: read by screen reader
  final String? audioUrl;
  final String? transcript; // deaf: shown as captions

  factory LessonSection.fromJson(Map<String, dynamic> j) => LessonSection(
        id: j['id'].toString(),
        heading: j['heading'] as String,
        body: j['body'] as String,
        simplifiedBody: j['simplified_body'] as String?,
        imageUrl: j['image_url'] as String?,
        imageAltText: j['image_alt_text'] as String?,
        audioUrl: j['audio_url'] as String?,
        transcript: j['transcript'] as String?,
      );
}

class Quiz {
  const Quiz({required this.id, required this.title, required this.questions});

  final String id;
  final String title;
  final List<QuizQuestion> questions;

  factory Quiz.fromJson(Map<String, dynamic> j) => Quiz(
        id: j['id'].toString(),
        title: j['title'] as String,
        questions: (j['questions'] as List)
            .map((q) => QuizQuestion.fromJson(q as Map<String, dynamic>))
            .toList(),
      );
}

class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.prompt,
    required this.options,
    required this.correctOptionId,
    this.explanation,
  });

  final String id;
  final String prompt;
  final List<QuizOption> options;
  final String correctOptionId;
  final String? explanation;

  factory QuizQuestion.fromJson(Map<String, dynamic> j) => QuizQuestion(
        id: j['id'].toString(),
        prompt: j['prompt'] as String,
        options: (j['options'] as List)
            .map((o) => QuizOption(
                  id: o['id'].toString(),
                  text: o['text'] as String,
                ))
            .toList(),
        correctOptionId: j['correct_option_id'].toString(),
        explanation: j['explanation'] as String?,
      );
}

class QuizOption {
  const QuizOption({required this.id, required this.text});

  final String id;
  final String text;
}

class Reward {
  const Reward({
    required this.id,
    required this.title,
    required this.description,
    required this.iconKey,
  });

  final String id;
  final String title;
  final String description;

  /// One of: star, trophy, streak, book, or anything else for the default icon.
  final String iconKey;
}

class DailyActivity {
  const DailyActivity({required this.day, required this.minutes});

  final DateTime day;
  final int minutes;
}

class DashboardStats {
  const DashboardStats({
    required this.completedLessons,
    required this.totalLessons,
    required this.averageQuizScore, // 0-100
    required this.streakDays,
    required this.minutesThisWeek,
    required this.weeklyActivity, // Monday..Sunday
  });

  final int completedLessons;
  final int totalLessons;
  final int averageQuizScore;
  final int streakDays;
  final int minutesThisWeek;
  final List<DailyActivity> weeklyActivity;
}
