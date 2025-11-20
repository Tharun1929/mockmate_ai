import 'package:flutter/material.dart';
import '../constants/app_constants.dart';

class ResponsiveUtils {
  static bool isMobile(BuildContext context) {
    return MediaQuery.of(context).size.width < AppConstants.mobileBreakpoint;
  }

  static bool isTablet(BuildContext context) {
    return MediaQuery.of(context).size.width >= AppConstants.mobileBreakpoint &&
           MediaQuery.of(context).size.width < AppConstants.tabletBreakpoint;
  }

  static bool isDesktop(BuildContext context) {
    return MediaQuery.of(context).size.width >= AppConstants.desktopBreakpoint;
  }

  static bool isTabletOrDesktop(BuildContext context) {
    return MediaQuery.of(context).size.width >= AppConstants.mobileBreakpoint;
  }

  static double getLogoSize(BuildContext context) {
    if (isMobile(context)) {
      return AppConstants.logoSizeMobile;
    } else if (isTablet(context)) {
      return AppConstants.logoSizeTablet;
    } else {
      return AppConstants.logoSizeDesktop;
    }
  }

  static double getResponsivePaddingValue(BuildContext context) {
    if (isMobile(context)) {
      return AppConstants.paddingM;
    } else if (isTablet(context)) {
      return AppConstants.paddingL;
    } else {
      return AppConstants.paddingXL;
    }
  }

  static double getResponsiveFontSize(BuildContext context, {
    double mobile = 16.0,
    double tablet = 18.0,
    double desktop = 20.0,
  }) {
    if (isMobile(context)) {
      return mobile;
    } else if (isTablet(context)) {
      return tablet;
    } else {
      return desktop;
    }
  }

  static EdgeInsets getResponsivePadding(BuildContext context) {
    if (isMobile(context)) {
      return const EdgeInsets.all(AppConstants.paddingM);
    } else if (isTablet(context)) {
      return const EdgeInsets.all(AppConstants.paddingL);
    } else {
      return const EdgeInsets.all(AppConstants.paddingXL);
    }
  }

  static double getMaxWidth(BuildContext context) {
    if (isMobile(context)) {
      return MediaQuery.of(context).size.width;
    } else if (isTablet(context)) {
      return 600;
    } else {
      return 800;
    }
  }
}
