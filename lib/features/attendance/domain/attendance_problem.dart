enum ProblemAction { none, retry, openAppSettings, openLocationSettings }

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
