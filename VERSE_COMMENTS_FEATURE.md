# Verse Comments Feature

## Overview

This feature allows admin users to add, edit, and delete comments for individual Bible verses. Comments are stored in Firebase Firestore and displayed below each verse.

## What Was Added

### 1. New Service: `VerseCommentsService`

**Location:** `lib/services/verse_comments_service.dart`

- Manages verse comments in Firestore
- Provides caching for better performance
- Methods:
  - `getComment(verseKey)` - Fetch a comment for a specific verse
  - `saveComment(verseKey, comment)` - Save or update a comment
  - `preloadComments(verseKeys)` - Batch load comments for multiple verses
  - `hasCommentInCache(verseKey)` - Check if a comment exists in cache
  - `getCachedComment(verseKey)` - Get cached comment without fetching

### 2. Updated Files

#### `lib/bindings/global_bindings.dart`

- Added `VerseCommentsService` to global bindings so it's available throughout the app

#### `lib/screens/verses/verses_controller.dart`

- Integrated comment preloading when verses are fetched
- Added methods to build verse keys (format: "bookId.chapterNumber.verseNumber")
- Added `getVerseKey()` method for UI to access verse keys

#### `lib/screens/verses/verses_screen.dart`

- Added comment display section below each verse
- Added "Add comment" button for admins (only visible on regular verses)
- Added edit icon for existing comments (admin only)
- Implemented comment dialog for adding/editing/deleting comments

## How It Works

### For Admin Users:

1. **Add Comment:** Click the "Add comment" button below any verse
2. **Edit Comment:** Click the edit icon next to an existing comment
3. **Delete Comment:** Click "Delete" button in the edit dialog, or save an empty comment

### For Regular Users:

- Comments are displayed below verses (read-only)
- Only verses with comments will show the comment section

### Data Structure in Firestore

**Collection:** `verse_comments`  
**Document ID:** `{bookId}.{chapterNumber}.{verseNumber}` (e.g., "GEN.1.1")

**Document fields:**

```json
{
  "comment": "The comment text",
  "updatedAt": "Firestore timestamp",
  "verseKey": "GEN.1.1"
}
```

## UI Features

- **Visual Design:** Comments appear in a styled container with a note icon
- **Admin Controls:** Edit button appears only for admins
- **Responsive:** Adapts to accessibility settings (text scaling)
- **Smart Display:** Only shows comment section when:
  - A comment exists (for all users), OR
  - User is admin (shows "Add comment" button)

## Notes

- Comments are only available for regular verses (not titles, subtitles, or introduction paragraphs)
- Comments are cached locally for performance
- Comments are preloaded when a chapter is opened to minimize loading delays
- The feature uses Firestore's batch queries (max 10 at a time) for efficient loading

## Firebase Security Rules (Recommended)

Add these rules to your Firestore security rules:

```javascript
match /verse_comments/{verseKey} {
  // Anyone can read comments
  allow read: if true;

  // Only admins can write/delete comments
  allow write: if request.auth != null &&
               get(/databases/$(database)/documents/users/$(request.auth.uid)).data.isAdmin == true;
}
```

## Future Enhancements (Optional)

- Add timestamp display for when comment was last updated
- Add author name for comments
- Support for rich text formatting in comments
- Comment history/versioning
- Multiple comments per verse (discussion thread style)
