/// Nijo, the job-seeker AI assistant (web: `services/jobseeker/assistant.ts`).
class AssistantEndpoints {
  const AssistantEndpoints._();

  static const access = '/assistant/access/';
  static const chat = '/assistant/chat/';
  /// Same as [chat], answered as Server-Sent Events (steps, words, done).
  static const chatStream = '/assistant/chat/stream/';
  static const conversations = '/assistant/conversations/';
  static String conversation(int id) => '/assistant/conversations/$id/';
  static String decide(int actionId, String decision) =>
      '/assistant/actions/$actionId/$decision/';
  static const activity = '/assistant/activity/';
  static const autoApply = '/assistant/auto-apply/';
  static const held = '/assistant/held/';
  static String answerHeld(int holdId) => '/assistant/held/$holdId/answer/';
  static String dismissHeld(int holdId) => '/assistant/held/$holdId/dismiss/';
  static const search = '/assistant/search/';
  static const pins = '/assistant/pins/';
  static String pin(int messageId) => '/assistant/messages/$messageId/pin/';
  static String feedback(int messageId) =>
      '/assistant/messages/$messageId/feedback/';
  static const memories = '/assistant/memories/';
  static String memory(int id) => '/assistant/memories/$id/';
  static const brief = '/assistant/brief/';
  static const interviewDay = '/assistant/interview-day/';
  static const journey = '/assistant/journey/';
  static const mockInterview = '/assistant/mock-interview/';
  static String proposal(int actionId) =>
      '/assistant/auto-apply/proposal/$actionId/';
}
