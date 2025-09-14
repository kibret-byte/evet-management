import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';

/// Comprehensive App Disposal Manager
/// 
/// Provides reusable disposal patterns for the entire application.
/// This ensures consistent resource cleanup across all components.
class AppDisposalManager {
  static final AppDisposalManager _instance = AppDisposalManager._internal();
  factory AppDisposalManager() => _instance;
  AppDisposalManager._internal();

  final List<Timer> _timers = [];
  final List<StreamSubscription> _subscriptions = [];
  final List<VideoPlayerController> _videoControllers = [];
  final List<TextEditingController> _textControllers = [];
  final List<FocusNode> _focusNodes = [];
  final List<AudioRecorder> _audioRecorders = [];
  final List<Function> _disposalCallbacks = [];
  bool _isDisposed = false;

  /// Register a timer for automatic disposal
  void registerTimer(Timer timer) {
    if (!_isDisposed) {
      _timers.add(timer);
      if (kDebugMode) {
        debugPrint('⏰ App: Registered timer for disposal: ${timer.hashCode}');
      }
    }
  }

  /// Register a stream subscription for automatic disposal
  void registerSubscription(StreamSubscription subscription) {
    if (!_isDisposed) {
      _subscriptions.add(subscription);
      if (kDebugMode) {
        debugPrint('📡 App: Registered subscription for disposal: ${subscription.hashCode}');
      }
    }
  }

  /// Register a video controller for automatic disposal
  void registerVideoController(VideoPlayerController controller) {
    if (!_isDisposed) {
      _videoControllers.add(controller);
      if (kDebugMode) {
        debugPrint('🎥 App: Registered video controller for disposal: ${controller.hashCode}');
      }
    }
  }

  /// Register a text controller for automatic disposal
  void registerTextController(TextEditingController controller) {
    if (!_isDisposed) {
      _textControllers.add(controller);
      if (kDebugMode) {
        debugPrint('📝 App: Registered text controller for disposal: ${controller.hashCode}');
      }
    }
  }

  /// Register a focus node for automatic disposal
  void registerFocusNode(FocusNode focusNode) {
    if (!_isDisposed) {
      _focusNodes.add(focusNode);
      if (kDebugMode) {
        debugPrint('🎯 App: Registered focus node for disposal: ${focusNode.hashCode}');
      }
    }
  }

  /// Register an audio recorder for automatic disposal
  void registerAudioRecorder(AudioRecorder recorder) {
    if (!_isDisposed) {
      _audioRecorders.add(recorder);
      if (kDebugMode) {
        debugPrint('🎤 App: Registered audio recorder for disposal: ${recorder.hashCode}');
      }
    }
  }

  /// Register a custom disposal callback
  void registerDisposalCallback(Function callback) {
    if (!_isDisposed) {
      _disposalCallbacks.add(callback);
      if (kDebugMode) {
        debugPrint('🔄 App: Registered disposal callback: ${callback.hashCode}');
      }
    }
  }

  /// Dispose of all registered resources
  void dispose() {
    if (_isDisposed) return;
    
    if (kDebugMode) {
      debugPrint('🧹 App: Disposing AppDisposalManager resources');
    }

    // Cancel all timers
    for (final timer in _timers) {
      if (!timer.isActive) continue;
      timer.cancel();
      if (kDebugMode) {
        debugPrint('⏰ App: Cancelled timer: ${timer.hashCode}');
      }
    }
    _timers.clear();

    // Cancel all subscriptions
    for (final subscription in _subscriptions) {
      subscription.cancel();
      if (kDebugMode) {
        debugPrint('📡 App: Cancelled subscription: ${subscription.hashCode}');
      }
    }
    _subscriptions.clear();

    // Dispose all video controllers
    for (final controller in _videoControllers) {
      controller.dispose();
      if (kDebugMode) {
        debugPrint('🎥 App: Disposed video controller: ${controller.hashCode}');
      }
    }
    _videoControllers.clear();

    // Dispose all text controllers
    for (final controller in _textControllers) {
      controller.dispose();
      if (kDebugMode) {
        debugPrint('📝 App: Disposed text controller: ${controller.hashCode}');
      }
    }
    _textControllers.clear();

    // Dispose all focus nodes
    for (final focusNode in _focusNodes) {
      focusNode.dispose();
      if (kDebugMode) {
        debugPrint('🎯 App: Disposed focus node: ${focusNode.hashCode}');
      }
    }
    _focusNodes.clear();

    // Dispose all audio recorders
    for (final recorder in _audioRecorders) {
      recorder.dispose();
      if (kDebugMode) {
        debugPrint('🎤 App: Disposed audio recorder: ${recorder.hashCode}');
      }
    }
    _audioRecorders.clear();

    // Execute custom disposal callbacks
    for (final callback in _disposalCallbacks) {
      try {
        callback();
        if (kDebugMode) {
          debugPrint('🔄 App: Executed disposal callback: ${callback.hashCode}');
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('❌ App: Error in disposal callback: $e');
        }
      }
    }
    _disposalCallbacks.clear();

    _isDisposed = true;
    
    if (kDebugMode) {
      debugPrint('✅ App: AppDisposalManager disposed successfully');
    }
  }

  /// Check if the manager has been disposed
  bool get isDisposed => _isDisposed;

  /// Get the number of registered resources
  int get resourceCount => _timers.length + _subscriptions.length + 
                          _videoControllers.length + _textControllers.length + 
                          _focusNodes.length + _audioRecorders.length + 
                          _disposalCallbacks.length;
}

/// Enhanced Mixin for StatefulWidget classes that need comprehensive disposal
mixin AppDisposableMixin<T extends StatefulWidget> on State<T> {
  final AppDisposalManager _appDisposalManager = AppDisposalManager();

  /// Register a timer for automatic disposal
  void registerTimer(Timer timer) {
    _appDisposalManager.registerTimer(timer);
  }

  /// Register a stream subscription for automatic disposal
  void registerSubscription(StreamSubscription subscription) {
    _appDisposalManager.registerSubscription(subscription);
  }

  /// Register a video controller for automatic disposal
  void registerVideoController(VideoPlayerController controller) {
    _appDisposalManager.registerVideoController(controller);
  }

  /// Register a text controller for automatic disposal
  void registerTextController(TextEditingController controller) {
    _appDisposalManager.registerTextController(controller);
  }

  /// Register a focus node for automatic disposal
  void registerFocusNode(FocusNode focusNode) {
    _appDisposalManager.registerFocusNode(focusNode);
  }

  /// Register an audio recorder for automatic disposal
  void registerAudioRecorder(AudioRecorder recorder) {
    _appDisposalManager.registerAudioRecorder(recorder);
  }

  /// Register a custom disposal callback
  void registerDisposalCallback(Function callback) {
    _appDisposalManager.registerDisposalCallback(callback);
  }

  /// Dispose of all registered resources
  void disposeAppResources() {
    _appDisposalManager.dispose();
  }

  /// Check if resources have been disposed
  bool get isAppDisposed => _appDisposalManager.isDisposed;

  @override
  void dispose() {
    disposeAppResources();
    super.dispose();
  }
}

/// Mixin for Provider classes that need disposal
mixin ProviderDisposableMixin {
  final AppDisposalManager _appDisposalManager = AppDisposalManager();

  /// Register a timer for automatic disposal
  void registerTimer(Timer timer) {
    _appDisposalManager.registerTimer(timer);
  }

  /// Register a stream subscription for automatic disposal
  void registerSubscription(StreamSubscription subscription) {
    _appDisposalManager.registerSubscription(subscription);
  }

  /// Register a custom disposal callback
  void registerDisposalCallback(Function callback) {
    _appDisposalManager.registerDisposalCallback(callback);
  }

  /// Dispose of all registered resources
  void disposeAppResources() {
    _appDisposalManager.dispose();
  }

  /// Check if resources have been disposed
  bool get isAppDisposed => _appDisposalManager.isDisposed;
}

/// Extension for BuildContext to access app disposal manager
extension AppDisposalExtension on BuildContext {
  AppDisposalManager get appDisposal => AppDisposalManager();
} 