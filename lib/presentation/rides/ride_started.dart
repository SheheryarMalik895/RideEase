import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/widgets/gradient_background.dart';
import '../../app/routes/app_routes.dart';

class RideStartedScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Get.back(),
          ),
          title:
              const Text('Ride Started', style: TextStyle(color: Colors.white)),
        ),
        body: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                color: Colors.white.withValues(alpha: 0.1 * 255),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundImage:
                        AssetImage('assets/images/driver_photo.png'),
                    radius: 28,
                  ),
                  title: Text('John Doe',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Toyota Prius',
                          style: TextStyle(color: Colors.white70)),
                      Text('ABC-1234', style: TextStyle(color: Colors.white70)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Icon(Icons.directions_car, color: Colors.greenAccent),
                  const SizedBox(width: 8),
                  Text('Driver is on the way',
                      style: TextStyle(color: Colors.white)),
                ],
              ),
              const Spacer(),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.deepPurple,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => Get.toNamed(AppRoutes.liveRideMap),
                child: const Text('Track Ride'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
