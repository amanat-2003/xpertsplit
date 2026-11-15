/// Who you're viewing on Person detail. Passed through the route's `extra`
/// from wherever the row was tapped (Home or People), so the header has a
/// name to show immediately -- a brand-new friend has no balance or history
/// row anywhere that could supply it.
class PersonRef {
  const PersonRef({required this.id, required this.name});

  final String id;
  final String name;
}
