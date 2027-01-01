# RoomMatch

RoomMatch is a SwiftUI iOS app for finding rooms and matching compatible roommates based on location and lifestyle preferences.

## Why RoomMatch

Finding a roommate is often random, location-biased, and hard to coordinate. RoomMatch combines room discovery, compatibility scoring, and in-app messaging so users can move from discovery to conversation in one flow.

## Core Features

- Email/password authentication with Firebase Auth, including password reset.
- Explore map with room pins, live map interactions, and quick actions.
- Search places using LocationIQ and reposition the map instantly.
- Post a room with title, rent, description, map pin, and optional photo.
- Honest listings: seat, room or flat, who is welcome, gate closing time, guest rules, bills and the total cost to move in. Anything the owner leaves out shows as "Not stated".
- A warning on listings that ask for more than one month's advance.
- Listings are hidden from other people when marked as taken, or after 30 days unless the owner confirms them.
- Edit or delete your own rooms from the map.
- Price range filtering (BDT 0 to BDT 20,000+).
- Gender-aware room filtering and roommate matching.
- Match engine with compatibility score and category breakdown.
- Real-time chat with unread counters backed by Firestore listeners.
- Block and report people, and report rooms. Blocked people disappear from your map, matches and messages. Once `firestore.rules` is published, the database also refuses messages between you.
- Reminders in chat to visit before paying.
- User profiles with editable lifestyle preferences and optional avatar upload.

## Visual Walkthrough

The following screenshot section is wired for the screenshots you provided.

| Screen | Preview |
|---|---|
| Roommate Matches list with score rings and quick chat action | ![Roommate Matches](docs/screenshots/01-roommate-matches.png) |
| Explore map room card (owner, rent, and message CTA) | ![Room Detail Card](docs/screenshots/02-room-detail-card.png) |
| Add Room flow with image picker, location pinning, and form | ![Add Room](docs/screenshots/03-add-room.png) |
| Authentication - Sign In | ![Sign In](docs/screenshots/04-auth-signin.png) |
| Authentication - Register | ![Register](docs/screenshots/05-auth-register.png) |
| Explore map with room pin and quick map controls | ![Explore Map](docs/screenshots/06-map-explore.png) |
| Filter sheet with interactive rent range slider | ![Filter Rooms](docs/screenshots/07-filter-rooms.png) |

Expected screenshot paths:

- docs/screenshots/01-roommate-matches.png
- docs/screenshots/02-room-detail-card.png
- docs/screenshots/03-add-room.png
- docs/screenshots/04-auth-signin.png
- docs/screenshots/05-auth-register.png
- docs/screenshots/06-map-explore.png
- docs/screenshots/07-filter-rooms.png

## Tech Stack

- SwiftUI (UI and navigation)
- MapKit + CoreLocation (map, pinning, user location)
- Firebase Auth (authentication)
- Firebase Firestore (rooms, users, chat, conversations)
- ImageKit API (room/profile image upload and deletion)

## Project Structure

```text
RoomMatch-CSE-3218/
  LICENSE
  README.md
  firebase.json
  firestore.rules
  docs/screenshots/
  scripts/
    seed_emulator.py
  RoomMatch/
    Package.swift
    Secrets.example.xcconfig
    Tests/
    RoomMatchUITests/
    RoomMatch/
      Models/
      Services/
      ViewModels/
      Views/
      Extensions/
      RoomMatchApp.swift
      Info.plist
      GoogleService-Info.plist
    RoomMatch.xcodeproj/
```

## Architecture Overview

RoomMatch follows an MVVM-style structure:

- Views: SwiftUI screens and reusable components.
- ViewModels: screen-level state management and async orchestration.
- Services: Firebase, image upload, location state, and matching logic.
- Models: Codable entities for users, rooms, conversations, and messages.

Primary data flow:

1. A view triggers an action (sign in, fetch rooms, post room, send message).
2. A view model validates input and calls the required service.
3. Service operations interact with Firebase/HTTP APIs.
4. Published state updates propagate back to the UI.

## Matching Logic

The matching pipeline is implemented in the service layer and currently uses these rules:

- Requires a custom map pin as the matching center. The pin is saved to your profile, so nearby users can match with you even if you have not posted a room. Clearing the pin removes it.
- Filters candidates to same-gender users (excluding self).
- Keeps candidates whose pin or listed room is within a 5 km radius. Taken and expired rooms don't count.
- Computes a score out of 100:
  - Proximity: up to 30 points
  - Sleep schedule: 20 points
  - Smoking preference: 15 points
  - Budget: 15 points when the smaller budget is at least 80% of the larger, 8 points from 60%
  - Cleanliness: 10 points (5 when one level apart)
  - Pets preference: 10 points
- If either person has not set a budget, it is left out and the score is scaled from the remaining 85 points.

## Firebase Data Model

Main collections used:

- users
- rooms
- conversations
- chats/{chatId}/messages
- users/{userId}/blocked (private to that user)
- reports (write-only from the app; read them in the Firebase console)

Conversation docs store participant metadata, last message fields, profile image URLs, and unread counts per user.

## Setup

### Prerequisites

- macOS with Xcode installed.
- Apple simulator or physical iPhone.
- Firebase project with Authentication and Firestore enabled.
- LocationIQ API key.
- ImageKit private key.

### Configuration

1. Open the project:
   - `RoomMatch/RoomMatch.xcodeproj`
2. Ensure `GoogleService-Info.plist` is present in `RoomMatch/RoomMatch/` for your Firebase project.
3. Copy `RoomMatch/Secrets.example.xcconfig` to `RoomMatch/RoomMatch/Secrets.xcconfig` and fill in:
   - `LOCATIONIQ_API_KEY`
   - `IMAGEKIT_PRIVATE_KEY`
4. Review `firestore.rules`, then publish it from the Firebase console or with `firebase deploy --only firestore:rules --project <your-project-id>`. This replaces the rules currently live in that project.
5. Build and run from Xcode.

## Run

1. Select the `RoomMatch` scheme.
2. Choose an iOS Simulator target.
3. Press Run in Xcode.

## Tests

The matching, filter and model logic is tested without a simulator:

```bash
swift test --package-path RoomMatch
```

GitHub runs the tests and builds the app for pull requests to `main`, and for any push whose latest commit message contains `[build]`.

### UI tests

The UI tests click through the real app in a simulator: signing in, registering, browsing, chatting, posting a room, reporting and blocking. They use local Firebase emulators with made-up people and the rules in `firestore.rules`, and never touch the live project. GitHub runs them for pull requests to `main` and for pushes whose latest commit message contains `[ui]`, and keeps the screenshots for a week. The steps are in `.github/workflows/ui-tests.yml`.

## Notes

- The project currently includes Firebase dependencies through Swift Package Manager.
- The minimum supported version is iOS 17.0.
- The ImageKit private key is bundled into the app and can be extracted from it. Before a public release, move uploads and deletes behind a small backend that holds the key.
- For production use, keep API keys and service config files out of public repositories.

## License

This project is licensed under the MIT License. See `LICENSE` for details.
