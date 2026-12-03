import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swaransh_academy/Core/widgets/student_fields_form.dart';

void main() {
  testWidgets('rebuilding a read-only student form preserves other focus', (
    tester,
  ) async {
    final chatInputFocus = FocusNode();

    Widget buildApp() {
      return MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              TextField(focusNode: chatInputFocus),
              const Expanded(
                child: SingleChildScrollView(
                  child: StudentFieldsForm(
                    isCreate: false,
                    controllers: {},
                    values: {},
                    editable: false,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    await tester.pumpWidget(buildApp());
    chatInputFocus.requestFocus();
    await tester.pump();

    expect(chatInputFocus.hasFocus, isTrue);

    await tester.pumpWidget(buildApp());

    expect(chatInputFocus.hasFocus, isTrue);
    chatInputFocus.dispose();
  });
}
