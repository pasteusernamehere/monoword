# Test Suite

Comprehensive test coverage for the RSVP EPUB Speed Reader.

## Structure

- `unit/` - Unit tests for business logic, services, and models
- `widget/` - Widget tests for UI components
- `integration/` - End-to-end integration tests
- `fixtures/` - Test data including EPUB files

## Running Tests

```bash
# Run all tests
flutter test

# Run specific test file
flutter test test/unit/word_tokenizer_test.dart

# Run with coverage
flutter test --coverage
```

## Test Principles

- TDD: Write failing test first, then implement
- Real EPUB files for integration tests (see fixtures/epubs/)
- Platform-specific behaviors tested separately
- No mocks unless absolutely unavoidable
