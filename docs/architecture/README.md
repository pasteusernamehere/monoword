# Architecture Documentation

This directory contains architectural decision records (ADRs) and technical documentation for the RSVP EPUB Speed Reader project.

## Structure

- `decisions/` - Architectural Decision Records documenting key technology and design choices
- Diagrams and system overviews will be added as the project evolves

## Key Architectural Principles

1. **Feature-oriented modular architecture** with clear separation of concerns
2. **Platform-independent core** - RSVP engine, EPUB parsing, and business logic remain platform-agnostic
3. **Platform abstractions** - Platform-specific functionality isolated behind interfaces
4. **Offline-first** - No network dependency for normal operation
5. **Privacy-focused** - No analytics, tracking, or telemetry
