# Plan

Catinder is a UIKit app in a Tinder-like style for cats. It has one main controller that switches between the Discovery and Favorites screens.

Discovery uses one fixture service instance and has separate loading, success and error states. It prevents multiple requests from running at the same time and keeps navigation available while a cat request is in progress.

Favorites are stored as Codable Cat objects in UserDefaults. This preserves the insertion order and supports safe repeated saves and removal. The selected breed filter is stored too

Acceptance criteria:

- After a fresh launch the app starts loading and shows Milo
- During loading, an indicator is visible and the Next and Favorite buttons are
  unavailable
- Meet next cat cycles through Milo, Luna, Leo and Milo again
- In the fail-first scenario an error and a Retry button are shown. Retry
  then shows Milo
- Favorite adds the current cat to Favorites only once. Repeated taps do not
  create duplicates
- The Favorites screen has an empty state, a saved-cat list in insertion order,
  a profile screen after tapping an avatar and cat removal
- Added and removed cats remain correct after the app is closed and relaunched
- The All, Tabby and Siamese filters show the right cats. Tabby cycles through
  Milo and Leo. Siamese shows Luna
- Changing a filter does not remove Favorites. The selected filter remains after
  relaunching the app
- All required accessibility identifiers and accessibility values are available
  for UI tests

AI usage: AI assisted with code review, debugging and interface refinements
