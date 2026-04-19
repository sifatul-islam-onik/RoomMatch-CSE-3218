# RoomMatch

RoomMatch is a SwiftUI iOS app for finding rooms and matching compatible roommates based on location and lifestyle preferences.

## Why RoomMatch

Finding a roommate is often random, location-biased, and hard to coordinate. RoomMatch combines room discovery, compatibility scoring, and in-app messaging so users can move from discovery to conversation in one flow.

## Core Features

- Email/password authentication with Firebase Auth.
- Explore map with room pins, live map interactions, and quick actions.
- Search places using LocationIQ and reposition the map instantly.
- Post a room with title, rent, description, map pin, and optional photo.
- Price range filtering (BDT 0 to BDT 20,000).
- Gender-aware room filtering and roommate matching.
- Match engine with compatibility score and category breakdown.
- Real-time chat with unread counters backed by Firestore listeners.
- User profiles with editable lifestyle preferences and optional avatar upload.
- Network-aware Firestore connectivity handling for smoother offline/online behavior.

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
- NWPathMonitor (network-state-aware Firestore toggling)

## Project Structure

```text
RoomMatch-CSE-3218/
  LICENSE
  README.md
  RoomMatch/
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

- Requires a custom map pin as the matching center.
- Filters candidates to same-gender users (excluding self).
- Keeps candidates within a 5 km radius.
- Computes a score out of 100:
  - Proximity: up to 40 points
  - Sleep schedule: 25 points
  - Smoking preference: 20 points
  - Pets preference: 15 points

## Firebase Data Model

Main collections used:

- users
- rooms
- conversations
- chats/{chatId}/messages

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
3. Configure these values via Xcode Build Settings, xcconfig, or environment-backed build variables:
   - `LOCATIONIQ_API_KEY`
   - `IMAGEKIT_PRIVATE_KEY`
4. Confirm these keys are referenced in `RoomMatch/RoomMatch/Info.plist`.
5. Build and run from Xcode.

## Run

1. Select the `RoomMatch` scheme.
2. Choose an iOS Simulator target.
3. Press Run in Xcode.

## Notes

- The project currently includes Firebase dependencies through Swift Package Manager.
- The target deployment setting in the project file is currently iOS 26.2.
- For production use, keep API keys and service config files out of public repositories.

## License

This project is licensed under the MIT License. See `LICENSE` for details.
