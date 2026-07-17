import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../providers/app_providers.dart';

class SubscriptionScreen extends ConsumerStatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  ConsumerState<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends ConsumerState<SubscriptionScreen> {
  Future<List<Package>>? _offeringsFuture;

  @override
  void initState() {
    super.initState();
    _fetchOfferings();
  }

  void _fetchOfferings() {
    final purchaseService = ref.read(purchaseServiceProvider);
    _offeringsFuture = purchaseService.getOfferings();
  }

  Future<void> _purchase(Package package) async {
    final purchaseService = ref.read(purchaseServiceProvider);
    final success = await purchaseService.purchasePackage(package);
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Success! You are now a Pro user.')),
      );
      Navigator.of(context).pop();
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Purchase failed or was cancelled.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Go Pro')),
      body: FutureBuilder<List<Package>>(
        future: _offeringsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('Could not load offerings.'));
          }

          final packages = snapshot.data!;
          return ListView.builder(
            itemCount: packages.length,
            itemBuilder: (context, index) {
              final package = packages[index];
              return Card(
                margin: const EdgeInsets.all(8),
                child: ListTile(
                  title: Text(package.storeProduct.title),
                  subtitle: Text(package.storeProduct.description),
                  trailing: Text(package.storeProduct.priceString),
                  onTap: () => _purchase(package),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
