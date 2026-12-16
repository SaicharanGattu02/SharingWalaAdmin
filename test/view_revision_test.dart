import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharingwalaadmin/widgets/view_revision.dart';

void main() {
  testWidgets('local updates rebuild once and expire on unmount', (tester) async {
    var builds = 0;
    var count = 0;
    late void Function(VoidCallback) update;
    await tester.pumpWidget(
      LocalValueBuilder(
        builder: (context, change) {
          builds++;
          update = change;
          return Text('$count', textDirection: TextDirection.ltr);
        },
      ),
    );
    update(() {
      count++;
      count++;
    });
    await tester.pump();
    expect(find.text('2'), findsOneWidget);
    expect(builds, 2);
    await tester.pumpWidget(const SizedBox());
    update(() => count++);
    expect(count, 2);
  });
}
