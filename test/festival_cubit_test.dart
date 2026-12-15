import 'package:flutter_test/flutter_test.dart';
import '../lib/bloc/festival/festival_cubit.dart';
import '../lib/bloc/festival/festival_state.dart';
import '../lib/bloc/festival/festival_repo.dart';

class FakeRepo implements FestivalRepo {
  bool fail = false;
  @override
  Future<Map<String, dynamic>> getFestival() async => {'enabled': false};
  @override
  Future<void> saveFestival(Map<String, dynamic> data) async {
    if (fail) throw Exception('offline');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('failed save keeps the loaded values and allows retry', () async {
    final repo = FakeRepo();
    final cubit = FestivalCubit(repo: repo);
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.status, FestivalStatus.loaded);
    repo.fail = true;
    await cubit.save({'enabled': true});
    expect(cubit.state.status, FestivalStatus.failure);
    expect(cubit.state.data!['enabled'], false);
    repo.fail = false;
    await cubit.save({'enabled': true});
    expect(cubit.state.status, FestivalStatus.saved);
    expect(cubit.state.data!['enabled'], true);
  });
}
