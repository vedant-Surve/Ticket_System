# Support Ticket Management System

A full-stack Support Ticket Management System that allows users to raise support requests, support agents to manage and resolve tickets, and administrators to oversee the entire support workflow.

The application is built using **Flutter, Node.js, Express.js, Firebase Authentication, and Cloud Firestore**.

## Features

### User (End User)
- Register and log in using email and password.
- Create support tickets with title, description, category, and priority.
- Attach images to support tickets.
- View and manage personally raised tickets.
- Track ticket status and assigned support agent.
- View ticket updates and comments.
- Confirm resolution or reopen a resolved ticket.

### Support Agent
- View assigned support tickets.
- Filter and sort tickets.
- Update ticket status.
- Respond to users through public comments.
- Add internal notes visible only to agents and administrators.
- Track ticket activity and history.

### Administrator
- View and manage all support tickets.
- Assign and reassign tickets to support agents.
- Manage users and their roles.
- Monitor ticket statistics and system activity.
- View dashboard analytics, including ticket status, priority, and category distribution.

## Technology Stack

| Component | Technology |
|---|---|
| Frontend | Flutter, Dart |
| Backend | Node.js, Express.js |
| Authentication | Firebase Authentication |
| Database | Cloud Firestore |
| File Storage | Firebase Storage |
| Backend Authentication | Firebase Admin SDK |
| API Communication | REST API |
| Version Control | Git and GitHub |

## Project Structure

```text
support-ticket-system/
│
├── support_ticket_frontend/
│   ├── lib/
│   │   ├── core/
│   │   ├── features/
│   │   │   ├── auth/
│   │   │   ├── user/
│   │   │   ├── agent/
│   │   │   └── admin/
│   │   ├── models/
│   │   ├── services/
│   │   └── shared/
│   ├── android/
│   ├── web/
│   └── pubspec.yaml
│
├── support_ticket_backend/
│   ├── src/
│   │   ├── config/
│   │   ├── controllers/
│   │   ├── middleware/
│   │   ├── routes/
│   │   ├── services/
│   │   ├── utils/
│   │   └── app.js
│   ├── server.js
│   ├── package.json
│   └── .env.example
│
└── README.md
```

## System Architecture

The application follows a client-server architecture.

1. Flutter handles the user interface and user interactions.
2. Firebase Authentication manages user registration and login.
3. Flutter obtains a Firebase ID token after authentication.
4. The ID token is sent to the Node.js backend through the Authorization header.
5. Firebase Admin SDK verifies the token on the backend.
6. The backend handles authorization, business logic, and database operations.
7. Cloud Firestore stores user profiles, tickets, comments, and ticket activity.
8. Firebase Storage is used for ticket attachments.

**Important:** Ticket data is accessed through the backend API. The Flutter application does not directly write ticket records to Firestore.

## Authentication and Role-Based Access Control

The system supports three roles:

| Role | Access |
|---|---|
| End User | Create and track personal tickets |
| Support Agent | Manage assigned tickets and respond to users |
| Admin | Manage users, agents, tickets, and analytics |

Newly registered users receive the `end_user` role by default.

Backend authorization ensures that users can only perform operations permitted by their assigned roles.

## Getting Started

### Prerequisites

Install the following tools:

- Flutter SDK
- Dart SDK
- Node.js and npm
- Git
- Firebase project
- Android Studio or VS Code

### 1. Clone the Repository

```bash
git clone https://github.com/vedant-Surve/Ticket_System.git
cd Ticket_System
```

### 2. Backend Setup

Navigate to the backend directory:

```bash
cd support_ticket_backend
```

Install dependencies:

```bash
npm install
```

Create a `.env` file using `.env.example` as a reference:

```env
PORT=5000
NODE_ENV=development
```

Configure Firebase Admin SDK:

1. Open your Firebase Console.
2. Navigate to Project Settings → Service Accounts.
3. Generate a private key.
4. Save the downloaded file as `serviceAccountKey.json`.
5. Place it in the `support_ticket_backend/` directory.

**Security:** Never commit `serviceAccountKey.json` or `.env` to GitHub.

Start the backend:

```bash
npm run dev
```

The backend will run at:

```text
http://localhost:5000
```

### 3. Flutter Frontend Setup

Open another terminal and navigate to the Flutter project:

```bash
cd support_ticket_frontend
```

Install dependencies:

```bash
flutter pub get
```

Configure Firebase for your Flutter application using FlutterFire CLI:

```bash
flutterfire configure
```

Run the application:

```bash
flutter run
```

For a web build:

```bash
flutter run -d chrome
```

## API Architecture

The backend exposes REST APIs for authentication, ticket management, user management, and administration.

| Method | Endpoint | Description |
|---|---|---|
| POST | `/api/auth/register-profile` | Create user profile |
| GET | `/api/auth/me` | Get authenticated user |
| POST | `/api/tickets` | Create ticket |
| GET | `/api/tickets` | Retrieve tickets |
| GET | `/api/tickets/:id` | Retrieve ticket details |
| PATCH | `/api/tickets/:id/assign` | Assign ticket |
| PATCH | `/api/tickets/:id/status` | Update ticket status |
| POST | `/api/tickets/:id/comments` | Add ticket comment |
| GET | `/api/admin/users` | Retrieve users |
| PATCH | `/api/admin/users/:uid/role` | Update user role |
| GET | `/api/admin/dashboard` | Retrieve dashboard analytics |

All protected API requests require a valid Firebase ID token:

```http
Authorization: Bearer <firebase_id_token>
```

## Ticket Lifecycle

Tickets move through defined workflow states:

```text
Open
  |
  v
In Progress
  |
  +------> Pending Info
  |             |
  |             v
  |         In Progress
  |
  v
Resolved
  |
  v
Closed
```

Resolved tickets can also be reopened when necessary.

## Security Considerations

- Firebase Authentication for identity verification.
- Firebase Admin SDK for backend token verification.
- Role-based access control.
- Backend-side input validation.
- Protected API endpoints.
- Sensitive credentials excluded through `.gitignore`.

## Development Status

The project is being developed as part of a four-week internship project.

Current implementation includes:
- Firebase Authentication integration.
- Node.js and Express backend setup.
- Firebase Admin SDK integration.
- User profile creation in Cloud Firestore.
- Firebase ID token verification.
- Authenticated user API.
- Role-based login and navigation.

Additional ticket management, agent workflows, administrator features, and analytics are planned as development progresses.

## Future Enhancements

- Push notifications using Firebase Cloud Messaging.
- Ticket SLA tracking and escalation.
- Advanced dashboard analytics.
- Ticket export functionality.
- API documentation using Swagger.
- Automated backend testing.

## Contributors

**Vedant Surve**

## License

This project is developed for educational and internship purposes.
