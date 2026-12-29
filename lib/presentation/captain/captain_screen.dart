import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';

import '../../app/app_theme.dart';
import '../../app/location_controller.dart';
import '../../app/modules/captain/captain_controller.dart';
import '../../core/data/booking.dart';
import '../../core/data/catalog.dart';
import '../../core/utils/money.dart';
import '../../core/utils/open_link.dart';
import '../../core/widgets/app_map.dart';
import '../../core/widgets/app_widgets.dart';
import '../rides/route_card.dart';
import 'vehicle_form.dart';

/// Everything a captain needs on one screen: online switch, requests, ride.
class CaptainScreen extends StatelessWidget {
  const CaptainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final captain = Get.find<CaptainController>();
    return Obx(() {
      if (!captain.isLoaded.value) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (captain.vehicle.value == null) return const VehicleForm();
      final ride = captain.ride.value;
      return ride == null ? _Waiting(captain) : _Driving(captain, ride);
    });
  }
}

PaymentOption _methodOf(Booking b) =>
    Catalog.payments.firstWhereOrNull((p) => p.id == b.paymentMethod) ??
    Catalog.payments.first;

class _Waiting extends StatelessWidget {
  final CaptainController captain;

  const _Waiting(this.captain);

  @override
  Widget build(BuildContext context) {
    final sub = TextStyle(fontSize: 13, color: context.colors.sub);
    final gps = Get.find<LocationController>();
    return Obx(() {
      final online = captain.isOnline.value;
      final v = captain.vehicle.value;
      return MapSheetLayout(
        map: const AppMap(),
        topRight: RoundButton(
            icon: Icons.directions_car_outlined,
            tooltip: 'Vehicle details',
            onTap: () => Get.to<void>(() => const VehicleForm())),
        sheet: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(online ? 'You are online' : 'You are offline',
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
            Text(
                !online
                    ? 'Go online to receive ride requests.'
                    : gps.position.value == null
                        ? 'Your location is off, so riders cannot see you.'
                        : 'Waiting for ${v?.type ?? ''} requests near you.',
                style: sub),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                    child:
                        Fact(Money.pkr(captain.earnedToday), 'Earned today')),
                const SizedBox(width: 12),
                Expanded(
                    child: Fact('${captain.finished.length}', 'Rides driven')),
              ],
            ),
            for (final b in captain.requests) ...[
              const SizedBox(height: 12),
              _RequestCard(captain, b, key: ValueKey(b.id)),
            ],
            const SizedBox(height: 16),
            if (online && gps.position.value == null) ...[
              PillButton(
                  label: 'Turn on location',
                  icon: Icons.my_location_rounded,
                  onTap: gps.fix),
              const SizedBox(height: 10),
            ],
            PillButton(
              label: online ? 'Go offline' : 'Go online',
              icon: Icons.power_settings_new_rounded,
              color: online ? context.colors.control : null,
              textColor: online ? AppTheme.danger : null,
              loading: captain.busy.value,
              onTap: online ? captain.goOffline : captain.goOnline,
            ),
          ],
        ),
      );
    });
  }
}

class _RequestCard extends StatelessWidget {
  final CaptainController captain;
  final Booking booking;

  const _RequestCard(this.captain, this.booking, {super.key});

  @override
  Widget build(BuildContext context) {
    final here = Get.find<LocationController>().position.value;
    final away =
        here == null ? null : Catalog.roadKm(here, booking.pickupPoint);
    final type =
        Catalog.rideTypes.firstWhereOrNull((t) => t.name == booking.rideType);
    final usual = type == null ? null : Catalog.quote(type, booking.km).usual;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                    booking.preferredDriverId == null
                        ? 'New request'
                        : '${booking.riderName} asked for you',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 10),
              Text(Money.pkr(booking.fare),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w600)),
            ],
          ),
          Text(
              [
                if (away != null) 'Pickup ${away.toStringAsFixed(1)} km away',
                'Trip ${booking.km.toStringAsFixed(1)} km',
              ].join('  •  '),
              style: TextStyle(fontSize: 12.5, color: context.colors.sub)),
          RouteSummary(pickup: booking.pickup, dropoff: booking.dropoff),
          if (usual != null && (usual - booking.fare).abs() >= 5)
            AmountRow('Usual fare', Money.pkr(usual)),
          AmountRow('Rider pays with', _methodOf(booking).title),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: PillButton.quiet(context,
                    label: 'Skip', onTap: () => captain.skip(booking)),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: Obx(() => PillButton(
                    label: 'Accept',
                    loading: captain.busy.value,
                    onTap: () => captain.accept(booking))),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Driving extends StatelessWidget {
  final CaptainController captain;
  final Booking ride;

  const _Driving(this.captain, this.ride);

  @override
  Widget build(BuildContext context) {
    final toPickup = ride.status == BookingStatus.captainAssigned;
    final waiting = ride.status == BookingStatus.captainArrived;
    final done = ride.status == BookingStatus.arrived ||
        ride.status == BookingStatus.completed;
    final LatLng target = toPickup ? ride.pickupPoint : ride.dropoffPoint;
    final due = ride.totalPaid ?? ride.fare;
    final method = _methodOf(ride);
    final byHand = !method.isWallet;
    final toCollect = byHand && !ride.paidByHand;
    final payment = ride.paidByHand
        ? 'Received by hand'
        : byHand
            ? 'Collect by ${method.title}'
            : ride.status == BookingStatus.completed
                ? 'Paid into your wallet'
                : 'Wallet payment';

    return Obx(() => MapSheetLayout(
          map: AppMap(
              pickup: ride.pickupPoint,
              dropoff: toPickup ? null : ride.dropoffPoint,
              route: captain.way.value?.points ?? const []),
          topRight: done || waiting
              ? null
              : RoundButton(
                  icon: Icons.navigation_rounded,
                  tooltip: 'Open in Maps',
                  onTap: () => openDirections(target)),
          sheet: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                  switch (ride.status) {
                    BookingStatus.captainAssigned => 'Drive to the pickup',
                    BookingStatus.captainArrived =>
                      'Waiting for ${ride.riderName}',
                    BookingStatus.onTrip => 'Drive to ${ride.dropoff}',
                    _ => 'Trip finished',
                  },
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w600)),
              const SizedBox(height: 14),
              AppCard(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Avatar(name: ride.riderName, size: 48),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(ride.riderName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w600)),
                        ),
                        if (ride.riderPhone.isNotEmpty && !done)
                          RoundButton(
                              icon: Icons.phone_rounded,
                              tooltip: 'Call the rider',
                              color: context.colors.bg,
                              onTap: () => callNumber(ride.riderPhone)),
                      ],
                    ),
                    RouteSummary(pickup: ride.pickup, dropoff: ride.dropoff),
                    AmountRow(payment, Money.pkr(due), strong: true),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              PillButton(
                label: switch (ride.status) {
                  BookingStatus.captainAssigned => 'I am at the pickup',
                  BookingStatus.captainArrived => 'Start trip',
                  BookingStatus.onTrip => 'End trip',
                  _ => toCollect ? 'Money received, done' : 'Done',
                },
                loading: captain.busy.value,
                onTap: switch (ride.status) {
                  BookingStatus.captainAssigned => captain.atPickup,
                  BookingStatus.captainArrived => captain.startTrip,
                  BookingStatus.onTrip => captain.endTrip,
                  _ => () async {
                      if (toCollect) await captain.confirmPayment();
                      captain.closeRide();
                    },
                },
              ),
              if (toCollect && !toPickup && !done) ...[
                const SizedBox(height: 10),
                PillButton(
                    label: 'Money received',
                    icon: Icons.payments_rounded,
                    color: context.colors.control,
                    textColor: context.colors.text,
                    onTap: captain.confirmPayment),
              ],
              if (toPickup) ...[
                const SizedBox(height: 10),
                PillButton(
                  label: 'I cannot make it',
                  color: context.colors.control,
                  textColor: AppTheme.danger,
                  onTap: () async {
                    if (await confirmSheet(
                        title: 'Give this ride back?',
                        message:
                            '${ride.riderName} will be matched with another captain.',
                        confirmLabel: 'Give back')) {
                      await captain.release();
                    }
                  },
                ),
              ],
            ],
          ),
        ));
  }
}
