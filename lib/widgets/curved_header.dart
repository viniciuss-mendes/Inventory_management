import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Clips a rectangle with a curved bottom edge.
class CurvedClipper extends CustomClipper<Path> {
  const CurvedClipper();

  @override
  Path getClip(Size size) {
    final height = size.height;
    final width = size.width;

    return Path()
      ..lineTo(0, height - 50)
      ..quadraticBezierTo(width / 2, height, width, height - 50)
      ..lineTo(width, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// App bar with a large curved colored header and a centered title.
class CurvedHeaderAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const CurvedHeaderAppBar({
    super.key,
    required this.title,
    required this.color,
    required this.titleColor,
    this.leading,
    this.automaticallyImplyLeading = true,
  });

  final String title;
  final Color color;
  final Color titleColor;
  final Widget? leading;
  final bool automaticallyImplyLeading;

  @override
  Size get preferredSize => const Size.fromHeight(150);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: automaticallyImplyLeading,
      backgroundColor: const Color.fromARGB(255, 255, 143, 105),
      toolbarHeight: 150,
      elevation: 0.3,
      leading: leading,
      flexibleSpace: ClipPath(
        clipper: const CurvedClipper(),
        child: Container(
          height: 250,
          width: double.infinity,
          color: color,
          child: Center(
            child: Text(
              title,
              style: GoogleFonts.prata(fontSize: 35, color: titleColor),
            ),
          ),
        ),
      ),
    );
  }
}
