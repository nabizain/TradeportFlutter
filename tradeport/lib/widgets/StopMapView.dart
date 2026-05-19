import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class StopMapView extends StatefulWidget {
  final double? lat;
  final double? lng;

  const StopMapView({super.key, this.lat, this.lng});

  @override
  State<StopMapView> createState() => _StopMapViewState();
}

class _StopMapViewState extends State<StopMapView> {
  late CameraPosition _initialPosition;
  Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();

    // If lat/lng are provided, center there; otherwise default to Durban
    final lat = widget.lat ?? -29.8587;
    final lng = widget.lng ?? 31.0218;

    _initialPosition = CameraPosition(
      target: LatLng(lat, lng),
      zoom: 14,
    );

    if (widget.lat != null && widget.lng != null) {
      _markers.add(Marker(
        markerId: const MarkerId("stop"),
        position: LatLng(widget.lat!, widget.lng!),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.lat == null || widget.lng == null) {
      return Container(
        height: 180,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.grey[300],
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Text("No location selected"),
      );
    }

    return Container(
      height: 180,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: GoogleMap(
          initialCameraPosition: _initialPosition,
          markers: _markers,
          zoomControlsEnabled: false,
          liteModeEnabled: true,
        ),
      ),
    );
  }
}