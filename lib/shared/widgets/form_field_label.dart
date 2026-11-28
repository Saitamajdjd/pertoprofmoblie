import 'package:flutter/material.dart';

/// External labels wrap at large accessibility text sizes and stay visible.
class FormFieldLabel extends StatelessWidget {
  const FormFieldLabel({required this.label, required this.child, super.key});
  final String label;
  final Widget child;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ExcludeSemantics(
        child: Text(label, style: Theme.of(context).textTheme.labelLarge),
      ),
      const SizedBox(height: 8),
      Semantics(label: label, child: child),
    ],
  );
}
