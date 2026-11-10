// Nijo's moods, and how the chat picks one — from the user's words and how
// the answer went. Same rules as the web's `Assistant/nijoMood.ts`.

import 'assistant_models.dart';

enum NijoMood {
  idle,
  happy,
  listening,
  thinking,
  celebrate,
  empathetic,
  concerned,
  surprised,
}

// English, Bangla script and Banglish. Checked in this order: empathy first.
final _empathetic = RegExp(
  [
    r"\b(sad|upset|depress\w*|stress\w*|anxious|anxiety|worried|tired|exhausted|sick|ill|unwell|lonely|hopeless|frustrat\w*|rejected|no luck|give up|lost my job|laid off)\b",
    r"\b(mon\s*(kharap|kharaf|valo\s*na|bhalo\s*na)|sorir\s*(kharap|kharaf)|shorir\s*(kharap|kharaf)|kosto|koshto|dukkho|ossustho|osustho|chinta|tension|hotash|hatash|bekar)\b",
    'মন খারাপ|শরীর খারাপ|কষ্ট|দুঃখ|অসুস্থ|চিন্তা|হতাশ|বেকার',
  ].join('|'),
  caseSensitive: false,
);
final _concerned = RegExp(
  [
    r"\b(angry|hate|worst|useless|stupid|terrible|not working|doesn'?t work|broken|bug)\b",
    r'\b(rag|faltu|baje|kaj kore na)\b',
    'রাগ|ফালতু|বাজে|কাজ করে না',
  ].join('|'),
  caseSensitive: false,
);
final _happy = RegExp(
  [
    r'\b(thanks?|thank you|thx|great|awesome|amazing|perfect|nice|love (it|this)|excellent|got the job|hired|selected|got an offer|yay)\b',
    r'\b(dhonnobad|dhanyabad|thank u|khushi|darun|osadharon|joss|onek valo|chakri peyechi|job peyechi)\b',
    'ধন্যবাদ|খুশি|দারুণ|অসাধারণ|চাকরি পেয়েছি',
  ].join('|'),
  caseSensitive: false,
);
final _surprised = RegExp(
  [r'\b(wow|omg|really\?|seriously|no way)\b', r'\b(ki bolen|sotti)\b', 'সত্যি']
      .join('|'),
  caseSensitive: false,
);

/// The mood the user's own words call for, or null.
NijoMood? moodFromText(String? text) {
  final t = text ?? '';
  if (t.trim().isEmpty) return null;
  if (_empathetic.hasMatch(t)) return NijoMood.empathetic;
  if (_concerned.hasMatch(t)) return NijoMood.concerned;
  if (_happy.hasMatch(t)) return NijoMood.happy;
  if (_surprised.hasMatch(t)) return NijoMood.surprised;
  return null;
}

/// Nijo's face on an answer: how it went first, then how the user felt.
NijoMood moodForAnswer(AssistantMessage answer, String? userText) {
  if (answer.isError) return NijoMood.concerned;
  final applied = answer.cards
      .whereType<AssistantApplyResultCard>()
      .any((c) => c.applied.isNotEmpty);
  final fromUser = moodFromText(userText);
  if (fromUser == NijoMood.empathetic || fromUser == NijoMood.concerned) {
    return fromUser!;
  }
  if (applied) return NijoMood.celebrate;
  return fromUser ?? NijoMood.idle;
}
