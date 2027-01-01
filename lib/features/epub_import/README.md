# Import

- `epub_parser_service.dart`: title, author, cover and chapters of an EPUB 2 or 3
  file, using `epub_pro`
- `import_controller.dart`: stores the file and adds the book, or undoes both;
  a file that is already in the library is refused
- `share_import_controller.dart`, `share_import_dialog.dart`,
  `share_import_listener.dart`: books shared from other apps, which the user
  confirms first
