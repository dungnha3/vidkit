# 🕵️ Báo cáo Quét Mã Nguồn Chuyên Sâu (Deep Scan Report)
Đã quét **60 files** và **19210 dòng code**.\n
## 🚨 Rủi ro Hiệu năng & Bộ nhớ (Memory/Performance)
- lib\services\vault_service.dart:107 ->   final inputBytes = await inputFile.readAsBytes();
- lib\services\vault_service.dart:133 ->   final inputBytes = await inputFile.readAsBytes();

## 🏛️ Lỗi Kiến trúc (Monolithic/Large Files)
- lib\features\browser\browser_screen.dart (2884 lines)
- lib\features\downloads\downloads_screen.dart (676 lines)
- lib\features\downloads\files_screen.dart (740 lines)
- lib\features\downloads\file_detail_screen.dart (736 lines)
- lib\features\downloads\providers\downloads_provider.dart (529 lines)
- lib\main.dart (747 lines)
- lib\screens\settings_screen.dart (1056 lines)
- lib\services\batch_grabber_service.dart (976 lines)
- lib\services\error_handler.dart (656 lines)
- lib\services\performance_service.dart (553 lines)
- lib\services\social_features_service.dart (535 lines)

## 🔒 Rủi ro Bảo mật (Security)
### Sinh số ngẫu nhiên không an toàn (Insecure Random):
- Không tìm thấy.
### Key/Secret bị hardcode:
- lib\config\env_config.dart:110 ->         final envVal = _getEnv('REVENUECAT_API_KEY_ANDROID', '');
- lib\config\env_config.dart:113 ->         final envVal = _getEnv('REVENUECAT_API_KEY_IOS', '');
- lib\config\env_config.dart:118 ->       return const String.fromEnvironment('REVENUECAT_API_KEY');
- lib\config\env_config.dart:120 ->     return const String.fromEnvironment('REVENUECAT_API_KEY_DEV');
- lib\services\purchase_service.dart:24 ->     final envKey = Platform.isAndroid ? 'REVENUECAT_API_KEY_ANDROID' : 'REVENUECAT_API_KEY_IOS';

## 🐛 Lỗi Logic & Khác (Bugs)
### Nuốt lỗi (Empty Catch Blocks):
- lib\features\downloads\file_detail_screen.dart:58 ->     } catch (_) {}
- lib\features\downloads\providers\downloads_provider.dart:354 ->           } catch (_) {}
- lib\features\downloads\providers\downloads_provider.dart:484 ->           } catch (_) {}
- lib\features\player\player_screen.dart:102 ->     } catch (_) {}
- lib\features\player\player_screen.dart:209 ->             } catch (_) {}
- lib\features\security\vault_screen.dart:151 ->               } catch (_) {}
- lib\main.dart:61 ->     } catch (_) {}
- lib\screens\settings_screen.dart:125 ->     } catch (_) {}
