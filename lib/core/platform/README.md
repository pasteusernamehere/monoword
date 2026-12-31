# Platform

Interfaces to what differs between devices, so that tests can replace it:

- `DocumentPicker`: choosing a file
- `DocumentStorage`: the app's copies of the books
- `SharedFileReceiver`: files shared from other apps

`implementations` contains the real ones, `providers.dart` connects them.
