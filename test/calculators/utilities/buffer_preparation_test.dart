import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/common/format.dart';
import 'package:pharma_calculators/calculators/utilities/buffer_preparation.dart';
import 'package:pharma_calculators/engines/buffers.dart';

import '../pump.dart';

void main() {
  testWidgets('example matches the engine, Clear resets', (t) async {
    await pumpScreen(t, const BufferPreparationScreen());
    await tapText(t, 'Example');
    final b = bufferSystems.first;
    final mass = bufferMass(0.05, 1000, false, b.mw);
    expect(find.text(fmt(mass, 4)), findsOneWidget);
    final steps = bufferProcedure(b, mass, 1000, '6.8');
    expect(find.text('2. ${steps[1]}'), findsOneWidget);
    await tapText(t, 'Clear');
    expect(find.text('Enter the concentration and the volume to prepare.'), findsOneWidget);
  });
}
