class Condition {
  const Condition(this.code, this.interface, this.context);
  final String code, interface, context;
}

const conditions = {
  'A': Condition('A', 'Static', 'Seated'),
  'B': Condition('B', 'Adaptive', 'Seated'),
  'C': Condition('C', 'Static', 'Walking'),
  'D': Condition('D', 'Adaptive', 'Walking'),
};
const latinSquare = [
  ['A', 'B', 'D', 'C'],
  ['B', 'C', 'A', 'D'],
  ['C', 'D', 'B', 'A'],
  ['D', 'A', 'C', 'B'],
];
List<Condition> conditionOrder(int participant) {
  if (participant < 1) throw ArgumentError('Participant must be positive');
  return latinSquare[(participant - 1) % 4].map((c) => conditions[c]!).toList();
}

class StudyTask {
  const StudyTask(this.id, this.target, this.note, this.featured);
  final int id, target;
  final String note;
  final List<int> featured;
}

const taskSets = [
  StudyTask(1, 1, 'No onions', [1, 9, 6, 12]),
  StudyTask(2, 2, 'Extra sauce', [7, 2, 10, 4]),
  StudyTask(3, 5, 'Leave at door', [5, 8, 11, 3]),
  StudyTask(4, 4, 'No onions', [12, 4, 1, 9]),
];
StudyTask taskFor(int participant, int conditionIndex) =>
    taskSets[(conditionIndex + ((participant - 1) ~/ 4) % 4) % 4];
const tlxItems = [
  'mental',
  'physical',
  'temporal',
  'effort',
  'frustration',
  'overall_performance',
];
