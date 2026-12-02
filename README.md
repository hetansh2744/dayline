# Dayline — Web Edition

A responsive browser-based version of Dayline's subway-arrivals-board calendar concept, built with React and Vite. This is a web edition; the original `DaylineApp.swift` remains the native SwiftUI iOS implementation.

## Run locally on Windows

1. Install Node.js LTS (Node 20+ recommended): https://nodejs.org/
2. Open this repository folder in VS Code.
3. In Terminal, run:

   ```powershell
   npm install
   npm run dev
   ```

4. Open the local address printed in the terminal (usually http://localhost:5173).

## Publish with GitHub Pages

This repository is named `dayline`, so its GitHub Pages project URL is `https://hetansh2744.github.io/dayline/`. The Vite `base` is configured as `/dayline/` and the workflow at `.github/workflows/deploy.yml` builds and deploys the site whenever code is pushed to `main`.

1. Push the web app files and `.github/workflows/deploy.yml` to the repository's `main` branch. Keep `DaylineApp.swift` if you still want the original iOS source in the same repository.
2. On GitHub, open **Settings → Pages**.
3. Under **Build and deployment → Source**, select **GitHub Actions**.
4. Open the **Actions** tab and wait for **Deploy Dayline to GitHub Pages** to finish successfully.
5. Visit **https://hetansh2744.github.io/dayline/**.

If you use Google Calendar, add `https://hetansh2744.github.io` as an **Authorized JavaScript origin** in your Google OAuth Web client. Then add a repository Actions secret named `VITE_GOOGLE_CLIENT_ID` containing the Web client ID: **Settings → Secrets and variables → Actions → New repository secret**. The workflow passes this value into the build. Do not put a Google client secret in this frontend app.

## Features

- Responsive subway-board-inspired calendar interface
- Previous/next day navigation and date picker
- Add, edit and delete local events
- Calendar filter and live countdown/status display
- Browser local storage for manually created events
- Optional Google Calendar read/sync integration (OAuth Web client ID required; Google events are read-only in this version)

## Important notes

- The app is local-first. Locally created events are stored in the browser that created them; they do not automatically sync between devices.
- Google Calendar integration reads calendars and events. Editing Google events is not implemented in this starter.
- The GitHub Pages deployment is public. Do not commit credentials, private data, or `.env` files.
