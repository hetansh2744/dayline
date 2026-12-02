# Dayline Web

A Windows-friendly browser rebuild of the Dayline arrivals-board calendar UI. This is a web app (React + Vite), not the original SwiftUI iPhone app.

## Run on Windows

1. Install Node.js LTS (Node 20+ recommended): https://nodejs.org/
2. Extract this ZIP.
3. Open the extracted `dayline-web` folder in VS Code.
4. Open Terminal > New Terminal and run:

   ```powershell
   npm install
   npm run dev
   ```

5. Open the local URL printed in the terminal, normally http://localhost:5173.

## What works immediately

- Responsive Dayline arrivals-board interface
- Previous/next day and date picker
- Add, edit and delete local events
- Calendar filter
- Live countdown/status display for today's events
- Local browser persistence (events remain after refresh)
- Sample events to demonstrate the interface

## Optional Google Calendar connection

Google Calendar needs your own OAuth Web client ID. A client ID is public configuration, not a client secret.

1. Open https://console.cloud.google.com/ and select/create your Google Cloud project.
2. Enable **Google Calendar API**.
3. Configure the OAuth consent screen.
4. Create an OAuth Client ID with application type **Web application**.
5. Add `http://localhost:5173` under **Authorized JavaScript origins**.
6. Copy the client ID.
7. In this project folder, copy `.env.example` to `.env` and replace the value:

   ```env
   VITE_GOOGLE_CLIENT_ID=your-client-id.apps.googleusercontent.com
   ```

8. Stop and restart the dev server (`Ctrl+C`, then `npm run dev`). Open Settings in Dayline and connect Google Calendar.

The Google integration currently reads calendars and events for the selected day. Google events are read-only in this starter; locally created events are editable and stored in this browser. This is intentional rather than pretending Google event writes have been tested.

## Notes

- No Google credentials are included. Never put a Google client secret in frontend code.
- This project is a fresh web implementation based on the SwiftUI file and the design description. The GitHub repository supplied contained only `DaylineApp.swift` and `README.md`, so the original historical website source and its exact Google integration could not be recovered from that repository.
