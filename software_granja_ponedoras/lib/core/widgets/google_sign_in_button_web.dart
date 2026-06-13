import 'package:flutter/material.dart';
import 'package:google_sign_in_web/web_only.dart' as web;

Widget buildGoogleSignInButton() {
  return web.renderButton(
    configuration: web.GSIButtonConfiguration(
      text: web.GSIButtonText.continueWith,
      theme: web.GSIButtonTheme.outline,
      size: web.GSIButtonSize.large,
      type: web.GSIButtonType.standard,
      shape: web.GSIButtonShape.rectangular,
      minimumWidth: 320,
      locale: 'es',
    ),
  );
}
