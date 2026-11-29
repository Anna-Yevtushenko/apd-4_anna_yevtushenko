# Homework 4 - Catinder

Catinder is an offline iOS app for discovering cats and saving favorites. It is
built with UIKit and uses the provided `FixtureCatService`, so no network access
is required

## Features

- Discovery screen with loading, success, error and retry states
- Cat browsing with the Meet next cat action
- Favorites with persistence across app launches
- Favorite removal and cat profile screens
- Breed filters for All, Tabby and Siamese cats
- Local cat photos and a custom interface
- Accessibility identifiers for UI testing

## Requirements
- Xcode 26.3
- iPhone 17 simulator with an iOS 26 runtime

## Run the tests
```sh
xcodebuild -project Catinder.xcodeproj -scheme Catinder \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -derivedDataPath /tmp/catinder-derived \
  -parallel-testing-enabled NO test
```

You can also open `Catinder.xcodeproj` in Xcode and press Command-U to run all
tests or Command-R to launch the app

## Project documentation

- `PLAN.md` describes the app structure and acceptance criteria
- `AGENT_WORKLOG.md` records implementation decisions, verification and AI use
- `TASKS_AND_GRADES.md` contains the complete grading criteria and bonus tasks
- `SUBMISSION.md` explains how to submit the repository URL and commit SHA
