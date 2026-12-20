import 'package:flutter/material.dart';
import '../models/retro_theme.dart';

class RetroWindow extends StatelessWidget {
final String title;
final RetroTheme theme;
final Widget child;
final Widget? trailingAction;
final VoidCallback? onTitleDragUpdate;

const RetroWindow({
super.key,
required this.title,
required this.theme,
required this.child,
this.trailingAction,
this.onTitleDragUpdate,
});

@override
Widget build(BuildContext context) {
return Container(
decoration: BoxDecoration(
color: theme.windowBg,
border: Border(
top: BorderSide(color: theme.windowBorderLight, width: 2),
left: BorderSide(color: theme.windowBorderLight, width: 2),
right: BorderSide(color: theme.windowBorderDark, width: 2),
bottom: BorderSide(color: theme.windowBorderDark, width: 2),
),
),
child: Column(
mainAxisSize: MainAxisSize.min,
children: [
Container(
height: 22,
padding: const EdgeInsets.symmetric(horizontal: 6),
decoration: BoxDecoration(
gradient: LinearGradient(
colors: [theme.titleBarStart, theme.titleBarEnd],
),
),
child: Row(
children: [
Text(
title.toUpperCase(),
style: TextStyle(
color: theme.titleBarText,
fontSize: 11,
fontWeight: FontWeight.bold,
letterSpacing: 1.1,
fontFamily: 'monospace',
),
),
const Spacer(),
if (trailingAction != null) trailingAction!,
],
),
),
Padding(
padding: const EdgeInsets.all(6),
child: child,
),
],
),
);
}
}

class RetroBevelButton extends StatelessWidget {
final String label;
final RetroTheme theme;
final VoidCallback onTap;
final EdgeInsets padding;

const RetroBevelButton({
super.key,
required this.label,
required this.theme,
required this.onTap,
this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
});

@override
Widget build(BuildContext context) {
return InkWell(
onTap: onTap,
child: Container(
padding: padding,
decoration: BoxDecoration(
color: theme.buttonFace,
border: Border(
top: BorderSide(color: theme.windowBorderLight, width: 1.5),
left: BorderSide(color: theme.windowBorderLight, width: 1.5),
right: BorderSide(color: theme.windowBorderDark, width: 1.5),
bottom: BorderSide(color: theme.windowBorderDark, width: 1.5),
),
),
child: Text(
label,
style: TextStyle(
color: theme.buttonText,
fontSize: 11,
fontWeight: FontWeight.bold,
fontFamily: 'monospace',
),
),
),
);
}
}
