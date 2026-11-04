# Messaging (Chat) and Notifications API Documentation (fron website available in job_web folder)

## Scope
This document describes the REST and WebSocket APIs used for:
- Messaging (conversations, message history, unread counts)
- Real-time chat events over WebSocket
- Notifications (list, mark read, preferences)

Includes: API endpoints, example cURL calls, user-facing flows, and source references.

---

## Common context
- Base REST URL: `VITE_BACKEND_URL`
- WebSocket base URL: `VITE_WS_URL`
- Auth: cookie-based HttpOnly session cookie is sent automatically for REST and WS upgrade.
- WebSocket path used by frontend: `${VITE_WS_URL}/ws/nidusjob/`

---

## 1) Messaging (REST)

Endpoints (REST):

- Get unread counts
  - Method: GET
  - Path: `/jobs/messages/unread-count/`

- Get conversations (paginated)
  - Method: GET
  - Path: `/jobs/messages/conversations/`
  - Query params: `page`, `page_size`

- Get message history with a user (paginated)
  - Method: GET
  - Path: `/jobs/messages/history/{other_user_id}/`
  - Query params: `page`, `page_size`

cURL examples:

```bash
# Unread counts
curl -X GET "${BASE_URL}/jobs/messages/unread-count/" -H "Accept: application/json" -b "sessionid=<cookie>"

# Conversations (first page)
curl -X GET "${BASE_URL}/jobs/messages/conversations/?page=1&page_size=50" -H "Accept: application/json" -b "sessionid=<cookie>"

# Message history with user 42
curl -X GET "${BASE_URL}/jobs/messages/history/42/?page=1&page_size=200" -H "Accept: application/json" -b "sessionid=<cookie>"
```

Response shapes (summary, see source types for full fields):
- `ChatMessage` — id, sender_id, recipient_id, content, message_type (text|image|video|audio|file), timestamp, is_read, file_url
- `Conversation` — user_id, user_full_name, last_message, last_message_time, unread_count
- `MessageUnreadCountResponse` — data.total_unread_count, unread_threads_count, unread_messages_count

---

## 2) Messaging (WebSocket / Real-time)

WebSocket connection:
- URL: `${VITE_WS_URL}/ws/nidusjob/`
- Authentication: HttpOnly session cookie sent automatically during WS upgrade; no token in URL required.

Client-sent payloads (examples):
- Open chat
  ```json
  { "type": "open_chat", "chat_with": 42 }
  ```
- Close chat
  ```json
  { "type": "close_chat", "chat_with": 42 }
  ```
- Send chat message
  ```json
  {
    "type": "chat_message",
    "recipient_id": 42,
    "content": "Hello",
    "message_type": "text"
  }
  ```
- Request unread counts
  ```json
  { "type": "get_unread_counts" }
  ```

Server-sent event types (payload examples summarized):
- `connection_established` — acknowledges connection
- `chat_message` — contains `message: ChatMessage` and optional unread metadata
- `open_chat_ack` — ack for open_chat
- `close_chat_ack` — ack for close_chat
- `unread_counts_updated` — `{ total_unread_count, thread_unread_count?, thread_user_id? }`
- `messages_seen` — indicates messages were seen by a user
- `chat_error` — error message

Notes:
- The frontend uses the WS events to update unread counts optimistically and to show notification toasts.
- WS reconnection and singleton connection are handled on the client side; the server should accept repeated `open_chat`/`close_chat` and idempotent messages.

---

## 3) Notifications (REST)

Endpoints:

- List notifications (paginated)
  - Method: GET
  - Path: `/jobs/notifications/`
  - Query params: `page`, `page_size`, `is_read`, `type`, `ordering`

- Mark a notification as read
  - Method: PATCH
  - Path: `/jobs/notifications/{id}/`
  - Body: `{ "is_read": true }`

- Mark all as read
  - Method: POST
  - Path: `/jobs/notifications/mark-all-read/`

- Delete notification
  - Method: DELETE
  - Path: `/jobs/notifications/{id}/`

- Delete all notifications
  - Method: DELETE
  - Path: `/jobs/notifications/delete-all/`

- Get preferences
  - Method: GET
  - Path: `/jobs/notifications/preferences/`

- Update preferences
  - Method: POST
  - Path: `/jobs/notifications/preferences/`
  - Body: partial `NotificationPreferences` fields (e.g., `receive_push_notifications`, `quiet_hours_enabled`)

cURL examples:

```bash
# List notifications
curl -X GET "${BASE_URL}/jobs/notifications/?page=1&page_size=20" -H "Accept: application/json" -b "sessionid=<cookie>"

# Mark notification 123 read
curl -X PATCH "${BASE_URL}/jobs/notifications/123/" -H "Content-Type: application/json" -b "sessionid=<cookie>" -d '{"is_read":true}'

# Mark all read
curl -X POST "${BASE_URL}/jobs/notifications/mark-all-read/" -H "Accept: application/json" -b "sessionid=<cookie>" -d '{}'

# Get preferences
curl -X GET "${BASE_URL}/jobs/notifications/preferences/" -H "Accept: application/json" -b "sessionid=<cookie>"

# Update preferences (disable push)
curl -X POST "${BASE_URL}/jobs/notifications/preferences/" -H "Content-Type: application/json" -b "sessionid=<cookie>" -d '{"receive_push_notifications":false}'
```

Response shapes (summary):
- `NotificationData` — id, notification_type, notification_type_display, notification_category, data (message, job info...), is_read, created_at
- `NotificationListResponse` — success, data: NotificationData[], pagination, stats (total, unread, read)
- `NotificationPreferences` — receive_email_notifications, receive_push_notifications, quiet_hours settings, disallowed_notification_types

---

## 4) User POV Flows

### Messaging (chat) flow
1. User opens Messages inbox — app calls `GET /jobs/messages/conversations/` to load conversations.
2. User taps a conversation — app may call `GET /jobs/messages/history/{other_user_id}/` to load recent messages.
3. When user opens chat, client sends WS `open_chat` to mark active thread server-side.
4. User types and sends a message — client sends a WS `chat_message` payload; server echoes `chat_message` events back to client and other participant(s).
5. Server sends `unread_counts_updated` or `chat_message` events to update unread counters and to show notifications.
6. When user leaves a chat, client sends `close_chat` to indicate inactivity.

### Notifications flow
1. App fetches notifications list via `GET /jobs/notifications/` and shows badges using `stats.unread`.
2. When a notification is clicked, app calls `PATCH /jobs/notifications/{id}/` to mark read and navigates to the related resource.
3. Real-time notifications arrive over WebSocket as `type: 'notification'` payloads; client shows toasts unless suppressed by current view.
4. User can change notification preferences via `POST /jobs/notifications/preferences/`.
5. User may clear individual or all notifications using `DELETE` endpoints or mark all as read.

---

## 5) Text-Based Diagrams

### Messaging (WS + REST)

```text
Inbox Page
  -> GET /jobs/messages/conversations/
  -> User opens conversation with user 42
    -> GET /jobs/messages/history/42/
    -> WS: send { type: "open_chat", chat_with: 42 }
    -> User sends message
      -> WS: send { type: "chat_message", recipient_id:42, content:"Hi" }
      -> Server broadcasts { type: "chat_message", message: ChatMessage }
    -> Server emits unread_counts updates as needed
```

### Notifications (REST + WS)

```text
App start
  -> GET /jobs/notifications/?page=1
  -> WS connected to ${VITE_WS_URL}/ws/nidusjob/
  -> Server pushes { type: 'notification', data: NotificationData }
    -> Client shows toast and updates local list/stats
  -> On click -> PATCH /jobs/notifications/{id}/ (is_read=true)
```

---

## 6) Source references (frontend)

- Messaging service: `src/services/message/messageService.ts`
- Message types (WebSocket events): `src/types/message.ts`
- Message listener / WS helpers: `src/hooks/message/useMessageListener.ts`
- Notification service: `src/services/notification/notificationService.ts`
- Notification types: `src/types/notification.ts`
- Notification WS listener and real-time handling: `src/hooks/notification/useNotificationListener.ts`
- Notification queries/hooks: `src/hooks/notification/useNotificationQueries.ts`
- Notification redirect logic: `src/hooks/notification/useNotificationRedirect.ts`

---

If you'd like, I can:
- add exact example responses copied from the types with full fields, or
- add direct file links with line numbers into this doc for quick navigation.

