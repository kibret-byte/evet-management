import 'package:flutter/material.dart';
import 'package:final_event/constants/app_constants.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:final_event/models/chat.dart';
import 'package:final_event/models/user_detail.dart';
import 'package:final_event/services/content_moderation_service.dart';
import 'package:final_event/utils/safe_context.dart';
import 'package:final_event/utils/app_disposal_manager.dart';
import 'package:record/record.dart';
import 'dart:async';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart' hide Category;
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart' as emoji_picker;

class MessageInput extends StatefulWidget {
  final Function(String, {String? replyToMessageId}) onSendMessage;
  final Function(String, String)? onSendFile;
  final bool isLoading;
  final String? hintText;
  final Message? replyToMessage;
  final VoidCallback? onCancelReply;
  final UserDetails? replyToSender;

  const MessageInput({
    super.key,
    required this.onSendMessage,
    this.onSendFile,
    this.isLoading = false,
    this.hintText,
    this.replyToMessage,
    this.onCancelReply,
    this.replyToSender,
  });

  @override
  State<MessageInput> createState() => _MessageInputState();
}

class _MessageInputState extends State<MessageInput> with AppDisposableMixin {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final _imagePicker = ImagePicker();
  bool _hasText = false;
  bool _isUploading = false;
  double _uploadProgress = 0;
  bool _isRecording = false;
  bool _isCancelling = false;
  final AudioRecorder _audioRecorder = AudioRecorder();
  String? _audioPath;
  Timer? _recordingTimer;
  int _recordingDuration = 0;
  bool _showEmojiPicker = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_updateHasText);
    
    // Register controllers for automatic disposal
    registerTextController(_controller);
    registerFocusNode(_focusNode);
    registerAudioRecorder(_audioRecorder);
  }

  @override
  void didUpdateWidget(MessageInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.replyToMessage != null && oldWidget.replyToMessage == null) {
      // Focus the text field when reply mode is activated
      _focusNode.requestFocus();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_updateHasText);
    _recordingTimer?.cancel();
    super.dispose();
  }

  void _updateHasText() {
    final hasText = _controller.text.trim().isNotEmpty;
    if (hasText != _hasText) {
      setState(() {
        _hasText = hasText;
      });
    }
  }

  Future<void> _handleSend() async {
    final message = _controller.text.trim();
    if (message.isNotEmpty) {
      try {
        // Check content appropriateness before sending
        final isAppropriate = await ContentModerationService().autoModerateContent(message);
        if (!isAppropriate) {
          SafeContext.of(context).showSnackBar(
            const SnackBar(
              content: Text('Message contains inappropriate content and cannot be sent.'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        widget.onSendMessage(
          message,
          replyToMessageId: widget.replyToMessage?.id,
        );
        _controller.clear();
        _focusNode.requestFocus(); // Keep focus after sending
      } catch (e) {
        SafeContext.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sending message: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _pickAndUploadFile() async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        setState(() {
          _isUploading = true;
          _uploadProgress = 0;
        });

        final storage = FirebaseStorage.instance;
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final path = 'chat_files/' + timestamp.toString() + '_' + pickedFile.name;
        final fileRef = storage.ref().child(path);

        UploadTask uploadTask;
        if (kIsWeb) {
          final bytes = await pickedFile.readAsBytes();
          uploadTask = fileRef.putData(bytes);
        } else {
          final file = File(pickedFile.path);
          uploadTask = fileRef.putFile(file);
        }

        uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
          setState(() {
            _uploadProgress = snapshot.bytesTransferred / snapshot.totalBytes;
          });
        });

        await uploadTask;
        final downloadUrl = await fileRef.getDownloadURL();

        if (widget.onSendFile != null) {
          widget.onSendFile!(downloadUrl, pickedFile.name);
        }

        setState(() {
          _isUploading = false;
          _uploadProgress = 0;
        });
      }
    } catch (e) {
      setState(() {
        _isUploading = false;
        _uploadProgress = 0;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error uploading file: $e')),
      );
    }
  }

  Future<void> _startRecording() async {
    final hasPermission = await _audioRecorder.hasPermission();
    if (hasPermission) {
      final dir = await getTemporaryDirectory();
      final filePath = '${dir.path}/audio_${DateTime.now().millisecondsSinceEpoch}.wav';
      await _audioRecorder.start(
        RecordConfig(
          encoder: AudioEncoder.wav,
          bitRate: 128000,
        ),
        path: filePath,
      );
      setState(() {
        _isRecording = true;
        _audioPath = filePath;
        _recordingDuration = 0;
      });
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        setState(() {
          _recordingDuration++;
        });
      });
    }
  }

  Future<void> _stopRecordingAndSend() async {
    if (!_isRecording) return;
    _recordingTimer?.cancel();
    final path = await _audioRecorder.stop();
    setState(() {
      _isRecording = false;
      _audioPath = null;
      _recordingDuration = 0;
    });
    if (path != null) {
      await _uploadAndSendAudio(path);
    }
  }

  Future<void> _uploadAndSendAudio(String filePath) async {
    setState(() {
      _isUploading = true;
      _uploadProgress = 0;
    });
    try {
      final file = File(filePath);
      if (!await file.exists() || await file.length() == 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recording failed or file is empty. Please try again.')),
        );
        setState(() {
          _isUploading = false;
          _uploadProgress = 0;
        });
        return;
      }
      final storage = FirebaseStorage.instance;
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'audio_$timestamp.wav';
      final ref = storage.ref().child('chat_audio/$fileName');
      final uploadTask = ref.putFile(file);
      uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
        setState(() {
          _uploadProgress = snapshot.bytesTransferred / snapshot.totalBytes;
        });
      });
      await uploadTask;
      final downloadUrl = await ref.getDownloadURL();
      if (widget.onSendFile != null) {
        widget.onSendFile!(downloadUrl, fileName);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error uploading audio: $e')),
      );
    } finally {
      setState(() {
        _isUploading = false;
        _uploadProgress = 0;
      });
    }
  }

  void _onEmojiSelected(Emoji emoji) {
    final text = _controller.text;
    final selection = _controller.selection;

    int start = selection.start;
    int end = selection.end;

    // If selection is invalid, append at the end
    if (start < 0 || end < 0) {
      start = end = text.length;
    }

    final newText = text.replaceRange(start, end, emoji.emoji);
    final newSelectionIndex = start + emoji.emoji.length;
    _controller.text = newText;
    _controller.selection = TextSelection.collapsed(offset: newSelectionIndex);
    setState(() {});
  }

  void _toggleEmojiPicker() {
    setState(() {
      _showEmojiPicker = !_showEmojiPicker;
      if (_showEmojiPicker) {
        FocusScope.of(context).unfocus();
      } else {
        _focusNode.requestFocus();
      }
    });
  }

  void _onMicPressed() async {
    if (_isRecording) {
      await _stopRecordingAndSend();
    } else {
      await _startRecording();
    }
  }

  void _onCancelRecording() async {
    if (_isRecording) {
      _recordingTimer?.cancel();
      await _audioRecorder.stop();
      setState(() {
        _isRecording = false;
        _audioPath = null;
        _recordingDuration = 0;
        _isCancelling = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_isUploading)
            LinearProgressIndicator(
              value: _uploadProgress,
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation<Color>(
                Theme.of(context).primaryColor,
              ),
            ),
          if (_isRecording)
            Container(
              color: Colors.red[50],
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.mic, color: Colors.red),
                  const SizedBox(width: 8),
                  Text('Recording... $_recordingDuration s', style: const TextStyle(color: Colors.red)),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.stop, color: Colors.red),
                    tooltip: 'Stop and send',
                    onPressed: _stopRecordingAndSend,
                  ),
                  IconButton(
                    icon: const Icon(Icons.cancel, color: Colors.grey),
                    tooltip: 'Cancel',
                    onPressed: _onCancelRecording,
                  ),
                ],
              ),
            ),
          if (widget.replyToMessage != null)
            Container(
              color: Colors.grey[100],
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 40,
                    color: Theme.of(context).primaryColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Replying to ${widget.replyToSender?.displayName ?? 'Unknown User'}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.replyToMessage?.content ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: widget.onCancelReply,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.emoji_emotions_outlined),
                  onPressed: _toggleEmojiPicker,
                  color: Theme.of(context).colorScheme.secondary,
                ),
                IconButton(
                  icon: const Icon(Icons.attach_file),
                  onPressed: _isUploading ? null : _pickAndUploadFile,
                  color: Theme.of(context).colorScheme.secondary,
                ),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            focusNode: _focusNode,
                            decoration: InputDecoration(
                              hintText: widget.hintText ?? 'Type a message...',
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                            ),
                            maxLines: null,
                            textCapitalization: TextCapitalization.sentences,
                            onSubmitted: (_) => _handleSend(),
                            enabled: !widget.isLoading && !_isRecording,
                            onTap: () {
                              if (_showEmojiPicker) {
                                setState(() {
                                  _showEmojiPicker = false;
                                });
                              }
                            },
                          ),
                        ),
                        if (_hasText)
                          IconButton(
                            icon: const Icon(Icons.send),
                            onPressed: widget.isLoading ? null : _handleSend,
                            color: Theme.of(context).primaryColor,
                          )
                        else
                          IconButton(
                            icon: Icon(_isRecording ? Icons.stop : Icons.mic),
                            color: Theme.of(context).primaryColor,
                            onPressed: widget.isLoading ? null : _onMicPressed,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_showEmojiPicker)
            SizedBox(
              height: 300,
              child: _buildEmojiPicker(),
            ),
        ],
      ),
    );
  }

  Widget _buildEmojiPicker() {
    return EmojiPicker(
      onEmojiSelected: (category, emoji) => _onEmojiSelected(emoji),
      config: Config(
        emojiViewConfig: const EmojiViewConfig(
          columns: 7,
          emojiSizeMax: 32.0,
        ),
      ),
    );
  }
}
