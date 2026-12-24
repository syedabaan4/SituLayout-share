import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_model.dart';
import 'adaptive/controls.dart';

class ResearcherAccess extends StatefulWidget {
  const ResearcherAccess({super.key});
  @override
  State<ResearcherAccess> createState() => _ResearcherAccessState();
}

class _ResearcherAccessState extends State<ResearcherAccess> {
  final code = TextEditingController();
  String error = '';
  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: code,
            obscureText: true,
            keyboardType: TextInputType.number,
            onTap: () => context.read<AppModel>().taps.hit('panel.code'),
            decoration: const InputDecoration(labelText: 'Researcher code'),
          ),
          Text(error),
          AdaptiveButton(
            id: 'panel.unlock',
            label: 'Open panel',
            onPressed: () {
              if (code.text == '1234') {
                Navigator.pop(context, true);
              } else {
                setState(() => error = 'Incorrect code');
              }
            },
          ),
          AdaptiveButton(
            id: 'panel.cancel',
            label: 'Cancel',
            onPressed: () => Navigator.pop(context, false),
          ),
        ],
      ),
    ),
  );
}
