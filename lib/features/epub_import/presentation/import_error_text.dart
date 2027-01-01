import '../../../l10n/l10n.dart';
import '../application/import_error.dart';

/// Explains an [ImportError] to the user.
extension ImportErrorText on ImportError {
  String text(AppLocalizations l10n) => switch (this) {
        FileUnreadable() => l10n.importErrorFileUnreadable,
        InvalidBook() => l10n.importErrorInvalidBook,
        BookNotSaved() => l10n.importErrorNotSaved,
        AlreadyInLibrary(:final title) =>
          l10n.importErrorDuplicate(l10n.bookTitle(title)),
        SharedFileNotEpub() => l10n.shareErrorNotEpub,
        MultipleFilesShared(:final count) =>
          l10n.shareErrorMultipleFiles(count),
        SharedFileUnreadable() => l10n.shareErrorUnreadable,
      };
}
