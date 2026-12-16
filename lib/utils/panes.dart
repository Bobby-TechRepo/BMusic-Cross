/// Moves screens between the phone layout's single stack and the wide layout's two: the
/// library on the left, and the player with Settings on the right.
typedef PaneStacks<T> = ({List<T> left, List<T> right});

PaneStacks<T> splitForWide<T>(
  List<T> stack, {
  required T home,
  required T player,
  required bool Function(T) isRight,
}) {
  final library = stack.where((route) => !isRight(route)).toList();
  final left = library.firstOrNull == home
      ? library
      : [home, ...library.where((route) => route != home)];
  final swapped = stack.where((route) => isRight(route) && route != player).lastOrNull;
  return (left: left, right: [player, ?swapped]);
}

List<T> mergeForPhone<T>(List<T> left, List<T> right, {required T player}) => [
  ...left,
  ...right.where((route) => route != player),
];

/// The right side holds the player, with at most one other screen on top.
List<T> openOnRight<T>(T route, {required T player}) =>
    route == player ? [player] : [player, route];
