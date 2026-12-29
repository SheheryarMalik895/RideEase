import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ride_ease/app/app_theme.dart';
import 'package:ride_ease/app/bindings/initial_binding.dart';
import 'package:ride_ease/app/location_controller.dart';
import 'package:ride_ease/app/modules/booking/booking_controller.dart';
import 'package:ride_ease/app/modules/captain/captain_controller.dart';
import 'package:ride_ease/app/routes/app_routes.dart';
import 'package:ride_ease/app/theme_controller.dart';
import 'package:ride_ease/core/data/booking.dart';
import 'package:ride_ease/core/data/catalog.dart';
import 'package:ride_ease/core/widgets/app_map.dart';
import 'package:ride_ease/main.dart';
import 'package:ride_ease/presentation/home/controllers/home_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'demo_captain.dart';
import 'support.dart';

late FakeFirebaseFirestore db;
late DemoCaptain captain;

Future<String> openBooking() async =>
    (await db.collection('bookings').get()).docs.last.id;

Future<void> start(WidgetTester tester, String route,
    {bool signedIn = true,
    bool withData = true,
    Size size = const Size(390, 844),
    ThemeMode mode = ThemeMode.light,
    double textScale = 1}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  AppTheme.useGoogleFonts = false;
  AppMap.showTiles = false;
  resetGet();
  SharedPreferences.setMockInitialValues({'theme_mode': mode.name});
  db = await fakeBackend(signedIn: signedIn, withData: withData);
  captain = DemoCaptain(db, type: 'Comfort', at: Catalog.places[1].point);
  if (signedIn) await captain.moveTo(captain.at);
  // Registered first, so the app does not create its own.
  Get.put(offlineMaps(), permanent: true);
  Get.put(
      LocationController(
          source: ({required ask, required background}) async =>
              Stream.value(Catalog.places[0].point)),
      permanent: true);
  registerControllers(await SharedPreferences.getInstance());
  await tester.pumpWidget(MyApp(initialRoute: route));
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(seconds: 1));
}

/// Unmounts the app and ends its timers.
Future<void> stop(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await Get.deleteAll(force: true);
  await tester.pump(const Duration(seconds: 5));
}

Future<void> wait(WidgetTester tester, [int ms = 600]) async {
  await tester.pump(const Duration(milliseconds: 20));
  await tester.pump(Duration(milliseconds: ms));
  await tester.pump(const Duration(milliseconds: 20));
}

Future<void> tapText(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await wait(tester);
}

void main() {
  testWidgets('books, rides and settles a trip', (tester) async {
    await start(tester, AppRoutes.home);
    expect(find.text('Hello Nasara!'), findsOneWidget);
    expect(find.text('Rs. 7,980'), findsWidgets);

    await tapText(tester, find.text('Where to?'));
    await tapText(tester, find.text('Farid Town').last);
    expect(find.text('Choose a ride'), findsOneWidget);
    await tapText(tester, find.text('Comfort'));
    await tapText(tester, find.text('Continue with Comfort'));
    expect(find.text('Confirm your ride'), findsOneWidget);

    final before = Get.find<BookingController>().fare.total;
    await tapText(tester, find.byTooltip('Raise the fare by 10'));
    await tapText(tester, find.byTooltip('Raise the fare by 10'));
    expect(Get.find<BookingController>().fare.total,
        (before / 10).floor() * 10 + 20);
    await tapText(tester, find.textContaining('Request Comfort'));
    expect(find.text('Finding your captain'), findsOneWidget);
    expect(find.text('1 captain nearby'), findsOneWidget);
    await tapText(tester, find.text('+50'));

    // From here on the captain's phone moves the ride.
    final id = await openBooking();
    await captain.accept(id);
    await wait(tester);
    expect(find.textContaining('Arriving in'), findsOneWidget);
    await captain.set(id, BookingStatus.captainArrived);
    await wait(tester);
    expect(find.text('Your captain is here'), findsOneWidget);
    await captain.set(id, BookingStatus.onTrip);
    await wait(tester);
    expect(find.text('On the way to Farid Town'), findsOneWidget);
    await captain.set(id, BookingStatus.arrived);
    await wait(tester);
    expect(find.text('You have arrived'), findsOneWidget);

    await tapText(tester, find.text('50'));
    await tapText(tester, find.textContaining('Finish, pay captain'));
    expect(find.text('Please pay your captain'), findsOneWidget);
    await tapText(tester, find.text('Done'));
    expect(find.text('Where to?'), findsOneWidget);
    await stop(tester);
  });

  testWidgets('a running ride can be left and reopened', (tester) async {
    await start(tester, AppRoutes.home);
    final booking = Get.find<BookingController>()
      ..setRoute(to: Catalog.places[2]);
    await booking.requestRide();
    await captain.accept(await openBooking());
    await wait(tester);
    expect(find.text('Ride to Farid Town'), findsWidgets);
    await tapText(tester, find.text('Open'));
    expect(find.textContaining('Arriving in'), findsOneWidget);
    await tapText(tester, find.byTooltip('Back'));
    expect(find.text('Open'), findsOneWidget);
    await stop(tester);
  });

  testWidgets('a captain registers, goes online and drives', (tester) async {
    await start(tester, AppRoutes.home);
    Get.find<HomeController>().tab.value = 3;
    await wait(tester);
    await tapText(tester, find.text('Drive with RideEase'));
    expect(find.text('Become a captain'), findsOneWidget);
    await tapText(tester, find.text('Continue'));
    expect(find.text('Enter the number plate'), findsOneWidget);
    for (final (label, value) in [
      ('Make and model', 'Suzuki Alto'),
      ('Number plate', 'SLM-2417'),
      ('Colour', 'White')
    ]) {
      final field = find.widgetWithText(TextFormField, label);
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
    }
    await tapText(tester, find.text('Continue'));
    expect(find.text('You are offline'), findsOneWidget);
    await tapText(tester, find.text('Go online'));
    expect(find.text('You are online'), findsOneWidget);

    await db.collection('bookings').add(
        demoRequest(from: Catalog.places[1], to: Catalog.places[4], fare: 300));
    await wait(tester);
    expect(find.text('New request'), findsOneWidget);
    expect(find.text('Rs. 300'), findsOneWidget);
    await tapText(tester, find.text('Accept'));
    expect(find.text('Drive to the pickup'), findsOneWidget);
    await tapText(tester, find.text('I am at the pickup'));
    expect(find.text('Waiting for Hira'), findsOneWidget);
    await tapText(tester, find.text('Money received'));
    expect(find.text('Received by hand'), findsOneWidget);
    await tapText(tester, find.text('Start trip'));
    await tapText(tester, find.text('End trip'));
    expect(find.text('Trip finished'), findsOneWidget);
    await tapText(tester, find.text('Done'));
    expect(find.text('You are online'), findsOneWidget);
    expect(find.text('Rs. 300'), findsOneWidget); // earned today
    await stop(tester);
  });

  testWidgets('signed-out visitors are sent to login', (tester) async {
    await start(tester, AppRoutes.home, signedIn: false, withData: false);
    expect(find.text('Welcome back'), findsOneWidget);
    await tapText(tester, find.text('Sign in'));
    expect(find.text('Enter your email'), findsOneWidget);
    await stop(tester);
  });

  testWidgets('splash opens home for a signed-in rider', (tester) async {
    await start(tester, AppRoutes.splash);
    await wait(tester, 1300);
    await wait(tester);
    expect(find.text('Hello Nasara!'), findsOneWidget);
    await stop(tester);
  });

  testWidgets('appearance setting really changes the theme', (tester) async {
    await start(tester, AppRoutes.home);
    await tapText(tester, find.byTooltip('Menu'));
    await tapText(tester, find.text('Settings').last);
    await tapText(tester, find.text('Dark'));
    expect(Get.find<ThemeController>().mode.value, ThemeMode.dark);
    final context = tester.element(find.text('Appearance'));
    expect(Theme.of(context).brightness, Brightness.dark);
    await stop(tester);
  });

  // Any RenderFlex overflow or build error fails these. All problems are
  // collected so one run shows every screen that needs work.
  const sizes = {
    'small phone, large text': (Size(320, 640), 1.3),
    'phone': (Size(390, 844), 1.0),
    'desktop': (Size(1280, 800), 1.0),
  };
  for (final MapEntry(key: name, value: (size, scale)) in sizes.entries) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('every screen fits: $name, ${mode.name}', (tester) async {
        final problems = <String>{};
        var screen = 'start';
        final report = FlutterError.onError;
        FlutterError.onError = (details) {
          final source = RegExp(r'\w+:file:\S+/lib/(\S+)')
              .firstMatch(details.toString())
              ?.group(1);
          problems.add('$screen: ${details.exceptionAsString()} ($source)');
        };

        try {
          await start(tester, AppRoutes.home,
              size: size, textScale: scale, mode: mode);
          final home = Get.find<HomeController>();
          for (var i = 0; i < 4; i++) {
            screen = 'tab $i';
            home.tab.value = i;
            await wait(tester, 300);
            await tester.drag(find.byType(ListView).hitTestable().first,
                const Offset(0, -900));
            await wait(tester, 300);
          }
          home.tab.value = 0;

          Get.find<BookingController>().setRoute(to: Catalog.places[4]);
          for (final route in [
            AppRoutes.nearbyMap,
            AppRoutes.searchLocation,
            AppRoutes.rideTypeSelection,
            AppRoutes.fareEstimate,
            AppRoutes.paymentMethod,
            AppRoutes.paymentSuccess,
            AppRoutes.addMoney,
            AppRoutes.transactionHistory,
            AppRoutes.promoCode,
            AppRoutes.cardManagement,
            AppRoutes.login,
            AppRoutes.signup,
            AppRoutes.forgotPassword,
            AppRoutes.onboarding,
          ]) {
            screen = route;
            Get.toNamed(route);
            await wait(tester);
            if (route == AppRoutes.onboarding) {
              for (var page = 2; page <= 3; page++) {
                screen = '$route page $page';
                await tester.fling(
                    find.byType(PageView), const Offset(-300, 0), 1000);
                await wait(tester);
              }
            }
            Get.back();
            await wait(tester);
          }

          final booking = Get.find<BookingController>();
          screen = 'searching';
          await booking.requestRide();
          Get.toNamed(AppRoutes.searchingDriver);
          await wait(tester);
          final id = await openBooking();
          screen = 'captain found';
          await captain.accept(id);
          await wait(tester);
          for (final step in [
            BookingStatus.captainArrived,
            BookingStatus.onTrip,
            BookingStatus.arrived
          ]) {
            screen = 'rider, ${step.name}';
            await captain.set(id, step);
            await wait(tester);
          }
          screen = 'receipt';
          final receipt = await booking.settle(rating: 5, tip: 50);
          Get.offNamed(AppRoutes.paymentSuccess, arguments: receipt);
          await wait(tester);
          Get.back();
          await wait(tester);

          screen = 'become a captain';
          Get.toNamed(AppRoutes.captain);
          await wait(tester);
          final me = Get.find<CaptainController>();
          await me.saveVehicle(const CaptainVehicle(
              type: 'Mini',
              name: 'Suzuki Alto',
              plate: 'SLM-1',
              color: 'White'));
          screen = 'captain offline';
          await wait(tester);
          screen = 'captain online with a request';
          await me.goOnline();
          final asked = await db.collection('bookings').add(demoRequest(
              from: Catalog.places[1], to: Catalog.places[4], fare: 300));
          await wait(tester);
          await me.accept(me.requests.single);
          for (final step in BookingStatus.values.sublist(1, 5)) {
            screen = 'captain, ${step.name}';
            await asked.update({'status': step.wire});
            await wait(tester);
          }
          await stop(tester);
        } finally {
          FlutterError.onError = report;
        }
        expect(problems, isEmpty, reason: problems.join('\n'));
      });
    }
  }
}
