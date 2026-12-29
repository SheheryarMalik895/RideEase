import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/app_widgets.dart';

/// Opens the dialer with [phone] filled in. The user still presses call.
Future<void> callNumber(String phone) =>
    _open(Uri(scheme: 'tel', path: phone.replaceAll(' ', '')), phone);

/// Turn-by-turn directions in the phone's map app.
Future<void> openDirections(LatLng to) => _open(
    Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '${to.latitude},${to.longitude}',
      'travelmode': 'driving',
    }),
    'No map app found');

Future<void> _open(Uri link, String fallback) async {
  try {
    if (await launchUrl(link, mode: LaunchMode.externalApplication)) return;
  } catch (_) {
    // Shown below.
  }
  toast('Could not open it', fallback, error: true);
}
