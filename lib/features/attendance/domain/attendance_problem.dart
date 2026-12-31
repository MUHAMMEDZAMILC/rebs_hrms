/// What the employee can do about a problem.
enum ProblemAction { none, retry, openAppSettings, openLocationSettings }

/// Why attendance could not be recorded, in words for the employee.
class AttendanceProblem implements Exception {
  const AttendanceProblem(
    this.title,
    this.message, {
    this.action = ProblemAction.none,
  });

  final String title;
  final String message;
  final ProblemAction action;

  @override
  String toString() => 'AttendanceProblem: $title';
}
