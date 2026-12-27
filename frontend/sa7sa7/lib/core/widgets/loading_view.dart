import 'package:material_ui/material_ui.dart';

/// Centered progress indicator for full-screen loading.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}
