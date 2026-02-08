import 'package:flutter/material.dart';
import 'package:flutter_chat_demo/constants/constants.dart';

class LoadingView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      child: Center(
        child: CircularProgressIndicator(
          color: ColorConstants.themeColor,
        ),
      ),
      color: Colors.white.withValues(alpha: 0.8),
    );
  }
}
