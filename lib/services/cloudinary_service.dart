import 'package:cloudinary_public/cloudinary_public.dart';
import 'dart:typed_data';

class CloudinaryService {
  // Cloudinary configuration
  final cloudinary = CloudinaryPublic(
    'dzmxauy6g', // Your cloud name
    'flutter_uploads', // Upload preset name
    cache: false,
  );

  /// Upload image from bytes (works for web and mobile)
  Future<String> uploadImage(Uint8List imageBytes, String fileName) async {
    try {
      CloudinaryResponse response = await cloudinary.uploadFile(
        CloudinaryFile.fromBytesData(
          imageBytes,
          identifier: fileName,
          resourceType: CloudinaryResourceType.Image,
        ),
      );

      return response.secureUrl; // Returns the image URL
    } catch (e) {
      throw Exception('Cloudinary upload failed: $e');
    }
  }

  /// Get optimized image URL with transformations
  String getOptimizedUrl(String publicId,
      {int width = 500, String quality = 'auto'}) {
    return 'https://res.cloudinary.com/dzmxauy6g/image/upload/w_$width,q_$quality/$publicId';
  }
}
