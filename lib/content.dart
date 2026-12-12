// Text content used around the app.

const triggers = ['Boredom', 'Stress', 'Loneliness', 'Late night', 'Social media', 'Tired', 'Anxiety', 'Sadness', 'Alone at home', 'Other'];
const moods = ['😣', '😕', '😐', '🙂', '😄'];
const moodNames = ['Awful', 'Low', 'Okay', 'Good', 'Great'];

const milestones = [1, 3, 7, 14, 21, 30, 45, 60, 90, 120, 180, 270, 365, 500, 730, 1000];
const milestoneNames = ['First Light', 'Three Strong', 'One Week', 'Fortnight', 'Habit Breaker', 'One Month', 'Six Weeks',
  'Two Months', 'Rewired', 'Four Months', 'Half Year', 'Nine Months', 'One Year', '500 Club', 'Two Years', 'Legend'];
const milestoneIcons = ['🌅', '🌱', '🗓️', '🛡️', '⛓️', '🌙', '🔥', '⚡', '🧠', '🏔️', '🌳', '🌟', '👑', '💎', '🦅', '🏆'];

const quotes = [
  'Every urge you ride out makes the next one weaker.',
  "You don't have to win the week. Just win the next ten minutes.",
  'Discipline is choosing what you want most over what you want now.',
  "The craving is temporary. The regret isn't.",
  "Your brain is healing every clean day, even when you can't feel it.",
  'Small wins, stacked daily, become a new life.',
  'A slip is data, not a verdict. Get back up.',
  'Boredom is a signal to build something, not to escape.',
  'You are not your urges. You are the one who notices them.',
  'Freedom feels uncomfortable before it feels good.',
  "Protect your mornings and your nights. That's where battles are won.",
  "The person you're becoming is worth the effort.",
  'Energy you stop wasting becomes energy you can invest.',
  'Strong isn\'t never feeling the urge. Strong is feeling it and walking away.',
  'Progress, not perfection.',
];

const encourage = [
  'This feeling will peak and fade within minutes.',
  "You've beaten this before. You can do it again.",
  'A few minutes of pleasure is not worth losing your streak.',
  'Stand up. Change rooms. Change the moment.',
  'Future you is watching. Make them proud.',
  "Urges are waves. Ride them, don't feed them.",
  'You are stronger than this moment.',
];

const actions = [
  ['💪', 'Do 20 push-ups or squats right now'],
  ['🚿', 'Splash cold water on your face'],
  ['🚶', 'Go for a 10-minute walk outside'],
  ['📵', 'Leave your phone in another room'],
  ['📞', 'Call or text a friend'],
  ['💧', 'Drink a full glass of water'],
  ['✍️', "Write down exactly what you're feeling"],
  ['🎧', 'Put on music and tidy something up'],
];

const pledgeText = "Today I choose to stay clean.\n\nI'll protect my mind, respect my time, and remember why I started. "
    "If an urge comes, I'll pause, breathe, and use the panic button.\n\nJust for today, I commit.";

/// Panic quiz: what are you feeling -> what to do about it.
const panicFeelings = [
  ['😩', 'Bored', 'Boredom wants stimulation, not porn. Pick something active with your hands for 15 minutes: cook, clean, draw, play an instrument, or go outside.'],
  ['😰', 'Stressed', 'Your brain is looking for quick relief. Do 2 more minutes of slow breathing, then write down the one thing stressing you and the next small step on it.'],
  ['🥺', 'Lonely', "What you actually want is connection. Message or call someone right now, even just to say hi. Or go somewhere with people around."],
  ['🥱', 'Tired', 'Tired brains have weak brakes. The best move is to put the phone outside the room and go to sleep.'],
  ['🔥', 'Aroused', "This is a physical wave and it will pass. Get up, move your body hard for 2 minutes (push-ups, squats), then take a cold shower."],
  ['😔', 'Sad or low', "Porn won't fix this feeling, it adds shame on top. Be kind to yourself: go for a walk, listen to music you love, or write what's on your mind."],
];

/// Self-assessment. Scored questions have scores 0..3, others are used to personalise.
class Question {
  final String q;
  final List<String> options;
  final bool scored;
  final String? saveAs;
  const Question(this.q, this.options, {this.scored = true, this.saveAs});
}

const assessment = [
  Question('How often do you currently watch porn?', ['Less than once a week', 'A few times a week', 'About once a day', 'Several times a day']),
  Question('How long has it been a habit?', ['Less than a year', '1-3 years', '3-5 years', 'More than 5 years']),
  Question("Have you tried to quit before and couldn't?", ['Never really tried', 'Once or twice', 'Many times', "I'm always trying"]),
  Question('Do you need more extreme content than before?', ['No', 'Sometimes', 'Often', 'Yes, clearly']),
  Question('How much time does it take on a typical day?', ['Under 15 minutes', '15-60 minutes', '1-2 hours', 'More than 2 hours']),
  Question('Does it affect your sleep, work or studies?', ['Not at all', 'A little', 'Noticeably', 'Severely']),
  Question('Does it affect your confidence or relationships?', ['Not at all', 'A little', 'Noticeably', 'Severely']),
  Question('Do you use it to cope with stress, boredom or loneliness?', ['Never', 'Sometimes', 'Often', 'Almost always']),
  Question('When do urges usually hit?', ['Late night', 'Morning', 'After work or school', 'When alone at home'], scored: false, saveAs: 'riskTime'),
  Question("What's your biggest trigger?", ['Boredom', 'Stress', 'Loneliness', 'Social media'], scored: false, saveAs: 'mainTrigger'),
  Question('What do you want most from quitting?', ['Better focus', 'Better relationships', 'More energy and confidence', 'Self-respect'], scored: false, saveAs: 'mainGoal'),
];

class AssessmentLevel {
  final String name, text;
  final int goal;
  const AssessmentLevel(this.name, this.text, this.goal);
}

AssessmentLevel levelFor(int score) {
  if (score <= 6) {
    return const AssessmentLevel('Mild', "The habit hasn't taken deep root. With a clear plan and a few changes to your routine you can break it quickly.", 30);
  }
  if (score <= 12) {
    return const AssessmentLevel('Moderate', "It's a real habit that affects parts of your life. Expect urges for the first few weeks; they get much weaker after that.", 60);
  }
  if (score <= 18) {
    return const AssessmentLevel('High', 'Your brain has strongly linked porn to relief. Recovery is very possible, but you need structure: blocker on, daily check-ins, and a plan for danger times.', 90);
  }
  return const AssessmentLevel('Severe', 'This is a strong compulsion and quitting will take real work. Use every tool here, tell someone you trust, and consider talking to a counsellor. 90 days is your first milestone.', 90);
}

const _basePlan = [
  ['Clear the ground', 'Delete saved content, bookmarks and apps that pull you back. Turn on the website blocker in More.'],
  ['Know your why', 'Add at least three reasons you\'re quitting under "Why I\'m quitting" on the Home screen.'],
  ['Map your triggers', 'Think about the last few times you gave in. What time was it? Where were you? How did you feel?'],
  ['Phone out of the bedroom', 'Charge your phone outside your bedroom tonight. Use a cheap alarm clock if you need one.'],
  ['Move your body', 'Do 20 minutes of exercise: a run, push-ups, anything that gets your heart rate up.'],
  ['Cold water reset', 'End your shower with 30-60 seconds of cold water. Notice how urges feel smaller afterwards.'],
  ['One week check', 'Look back at your first week. What helped most? Write it in a check-in note.'],
  ['Plan the danger hours', 'Pick your riskiest time of day and plan a specific activity for it.'],
  ['Talk to someone', "Tell one trusted person you're working on this, or write it in a letter you never send."],
  ['Urge surfing', 'Next urge: set a 10-minute timer and just watch it rise and fall without acting on it.'],
  ['Clean your feed', 'Unfollow accounts that push suggestive content. Mute words that trigger you.'],
  ['Build a replacement', 'Choose a hobby for idle time: an instrument, drawing, a language, a sport.'],
  ['Sleep routine', 'Set a fixed bedtime and stop screens 30 minutes before it.'],
  ['Two weeks strong', "Reward yourself with something healthy you've wanted for a while."],
  ['Gratitude list', "Write down five things you're grateful for today."],
  ['Get outside', 'Spend at least 30 minutes outdoors, ideally in sunlight or nature.'],
  ['Real connection', 'Meet or call a friend or family member. Connection is the opposite of addiction.'],
  ['Learn the science', 'Read about dopamine, habits and how the brain heals. Understanding weakens cravings.'],
  ['Fix the boredom gaps', 'List three things to do whenever you feel bored, and keep the list handy.'],
  ['Self-talk check', 'Catch negative thoughts about yourself today and answer each with something kinder and true.'],
  ['Habit broken', 'Three weeks! New pathways are forming. Write how you feel compared to day one.'],
  ['Digital declutter', "Spend 30 minutes tidying your phone: remove apps you don't need, set screen-time limits."],
  ['Strength day', 'Push yourself in a workout. Turn restless energy into something that builds you up.'],
  ['Help someone', 'Do something kind for someone today without expecting anything back.'],
  ['Relapse plan', "Write what you'll do if you slip: no shame spiral. Log it, learn, restart immediately."],
  ['Long-term vision', 'Describe the person you want to be in one year. What does your day look like?'],
  ['Mindful minutes', 'Do the breathing exercise for 5 minutes, even without an urge.'],
  ['Review your triggers', 'Open Progress and check your trigger breakdown. Make one change against your top trigger.'],
  ['Celebrate progress', "Count the hours you've won back this month and what you did with them."],
  ['Commit to the next 30', 'You finished the plan! Set your next goal and restart the plan if it helped.'],
];

const _triggerTasks = {
  'Boredom': ['Boredom kit', 'Your top trigger is boredom. Make a list of 10 things you can do the moment you feel bored, and keep it in your notes.'],
  'Stress': ['Stress valve', 'Your top trigger is stress. Pick a 5-minute stress release (walk, breathing, push-ups) and do it today before stress builds.'],
  'Loneliness': ['Reach out', 'Your top trigger is loneliness. Message three people today, and plan one meet-up this week.'],
  'Social media': ['Feed detox', 'Your top trigger is social media. Log out of the worst app for 7 days, or delete it from your phone.'],
};

const _riskTasks = {
  'Late night': 'Your danger time is late night. Set a hard "phone down" time and keep the phone outside the bedroom.',
  'Morning': 'Your danger time is the morning. Get out of bed as soon as you wake up and don\'t touch the phone for 30 minutes.',
  'After work or school': 'Your danger time is right after work or school. Plan a fixed activity for that hour: gym, walk, or a hobby.',
  'When alone at home': 'Your danger time is being home alone. Work from a shared space or go out when the house is empty.',
};

/// The 30-day plan, personalised by the assessment answers.
List<List<String>> buildPlan(String mainTrigger, String riskTime) {
  final p = _basePlan.map((e) => [e[0], e[1]]).toList();
  final t = _triggerTasks[mainTrigger];
  if (t != null) p[2] = [t[0], t[1]];
  final r = _riskTasks[riskTime];
  if (r != null) p[7] = ['Plan the danger hours', r];
  return p;
}

const howItWorks = [
  ['🧠', 'Why quitting works', 'Porn floods your brain with dopamine. Over time you need more to feel normal, and everyday life feels flat. When you stop, your brain slowly resets. Most people notice better energy, focus and mood within weeks.'],
  ['⏱️', 'The streak', 'Your streak counts every second since your last relapse. Badges and your tree grow with it. A relapse resets the counter, but your best streak and all your progress stay.'],
  ['🆘', 'Panic button', 'When an urge hits, press it. It walks you through stopping, breathing, understanding the feeling and acting on it. Urges usually fade in 10-20 minutes.'],
  ['📝', 'Check-ins and logs', "Log your mood daily, and log urges even when you win. Progress shows you your triggers and danger times so you can plan for them."],
  ['🛡️', 'Website blocker', "It filters adult sites on the whole phone through a local VPN. Only website lookups go through it. Turn on Always-on VPN in Android settings so it can't be switched off easily."],
  ['🤖', 'AI coach', 'Talk through urges, setbacks or plans with an AI coach. It uses your own Anthropic API key, which stays on this phone.'],
];
