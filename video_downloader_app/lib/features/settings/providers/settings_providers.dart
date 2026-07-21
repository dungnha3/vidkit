import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/services/ad_service.dart';
import 'package:video_downloader_app/services/purchase_service.dart';

final adServiceProvider = Provider<AdService>((ref) => AdService.instance);
final purchaseServiceProvider = Provider<PurchaseService>(PurchaseService.new);
