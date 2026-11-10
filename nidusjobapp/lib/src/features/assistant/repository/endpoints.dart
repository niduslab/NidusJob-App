/// Nijo, the job-seeker AI assistant (web: `services/jobseeker/assistant.ts`).
class AssistantEndpoints {
  const AssistantEndpoints._();

  static const access = '/assistant/access/';
  static const chat = '/assistant/chat/';
  static const conversations = '/assistant/conversations/';
  static String conversation(int id) => '/assistant/conversations/$id/';
  static String decide(int actionId, String decision) =>
      '/assistant/actions/$actionId/$decision/';
  static const activity = '/assistant/activity/';
  static const autoApply = '/assistant/auto-apply/';
  static const held = '/assistant/held/';
  static String answerHeld(int holdId) => '/assistant/held/$holdId/answer/';
  static String dismissHeld(int holdId) => '/assistant/held/$holdId/dismiss/';
}
