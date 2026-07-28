/// Domain entity — a message a user wants to send to the school
/// administrator. Kept as a plain immutable class (not Freezed) since it's a
/// simple one-shot value object with no need for JSON mapping or codegen.
library;

class ContactRequest {
  const ContactRequest({
    required this.name,
    required this.email,
    this.phone,
    required this.subject,
    required this.message,
  });

  final String name;
  final String email;
  final String? phone;
  final String subject;
  final String message;
}