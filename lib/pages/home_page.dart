import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_chat_demo/constants/constants.dart';
import 'package:flutter_chat_demo/models/models.dart';
import 'package:flutter_chat_demo/pages/breathing_page.dart';
import 'package:flutter_chat_demo/pages/pages.dart';
import 'package:flutter_chat_demo/providers/providers.dart';
import 'package:flutter_chat_demo/utils/utils.dart';
import 'package:flutter_chat_demo/widgets/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:flutter_chat_demo/providers/auth_provider.dart';

import 'mood_tracker_page.dart';
import 'package:flutter_chat_demo/pages/mood_history_page.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_chat_demo/pages/appointment_page.dart';
import 'package:flutter_chat_demo/pages/medication_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State createState() => HomePageState();
}

class HomePageState extends State<HomePage> {
  // --- FIREBASE & NOTIFICATION SERVICES ---
  final _firebaseMessaging = FirebaseMessaging.instance;
  final _flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  // --- STATE VARIABLES ---
  final _listScrollController = ScrollController();
  int _limit = 20; // Pagination limit (lazy loading)
  final _limitIncrement = 20;
  String _textSearch = "";
  bool _isLoading = false;

  // --- PROVIDERS (State Management) ---
  // Accessing global state for Auth and Home logic
  late final _authProvider = context.read<AuthProvider>();
  late final _homeProvider = context.read<HomeProvider>();
  late final String _currentUserId;

  // --- SEARCH UTILITIES ---
  // Debouncer prevents API calls on every single keystroke
  final _searchDebouncer = Debouncer(milliseconds: 300);
  final _btnClearController = StreamController<bool>();
  final _searchBarController = TextEditingController();

  // --- MENU CONFIGURATION ---
  final _menus = <MenuSetting>[
    MenuSetting(title: 'Settings', icon: Icons.settings),
    MenuSetting(title: 'Log out', icon: Icons.exit_to_app),
  ];

  get body => null;

  @override
  void initState() {
    super.initState();

    // ==========================================================
    // 1. SECURITY CHECK (Authentication Guard)
    // We verify if the user has a valid ID in our AuthProvider.
    // If not, we immediately redirect them to the Login Page
    // to prevent unauthorized access.
    // ==========================================================
    if (_authProvider.userFirebaseId?.isNotEmpty == true) {
      _currentUserId = _authProvider.userFirebaseId!;
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => LoginPage()),
        (_) => false,
      );
    }

    // Initialize Notification Listeners
    _registerNotification();
    _configLocalNotification();

    // Add scroll listener for pagination (Lazy Loading)
    _listScrollController.addListener(_scrollListener);
  }

  // ==========================================================
  // 2. PUSH NOTIFICATIONS SETUP
  // Requests permission from the user and listens for incoming
  // messages from Firebase Cloud Messaging (FCM).
  // ==========================================================
  void _registerNotification() {
    _firebaseMessaging.requestPermission();

    FirebaseMessaging.onMessage.listen((message) {
      print('onMessage: $message');
      if (message.notification != null) {
        _showNotification(message.notification!);
      }
      return;
    });

    _firebaseMessaging.getToken().then((token) {
      print('push token: $token');
      if (token != null) {
        // Save device token to Firestore so other users can send notifications to this device
        _homeProvider.updateDataFirestore(FirestoreConstants.pathUserCollection,
            _currentUserId, {'pushToken': token});
      }
    }).catchError((err) {
      Fluttertoast.showToast(msg: err.message.toString());
    });
  }

  void _configLocalNotification() {
    final initializationSettingsAndroid =
        AndroidInitializationSettings('app_icon');
    final initializationSettingsIOS = DarwinInitializationSettings();
    final initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );
    _flutterLocalNotificationsPlugin.initialize(initializationSettings);
  }

  // Logic to load more users when scrolling to the bottom
  void _scrollListener() {
    if (_listScrollController.offset >=
            _listScrollController.position.maxScrollExtent &&
        !_listScrollController.position.outOfRange) {
      setState(() {
        _limit += _limitIncrement;
      });
    }
  }

  void _onItemMenuPress(MenuSetting choice) {
    if (choice.title == 'Log out') {
      _handleSignOut();
    } else {
      Navigator.push(
          context, MaterialPageRoute(builder: (_) => SettingsPage()));
    }
  }

  void _showNotification(RemoteNotification remoteNotification) async {
    final androidPlatformChannelSpecifics = AndroidNotificationDetails(
      Platform.isAndroid
          ? 'com.dfa.flutterchatdemo'
          : 'com.duytq.flutterchatdemo',
      'Flutter chat demo',
      playSound: true,
      enableVibration: true,
      importance: Importance.max,
      priority: Priority.high,
    );
    final iOSPlatformChannelSpecifics = DarwinNotificationDetails();
    final platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
      iOS: iOSPlatformChannelSpecifics,
    );

    print(remoteNotification);

    await _flutterLocalNotificationsPlugin.show(
      0,
      remoteNotification.title,
      remoteNotification.body,
      platformChannelSpecifics,
      payload: null,
    );
  }

  // ==========================================================
  // 3. LOGOUT LOGIC
  // Clears the session from the Provider and redirects to Login.
  // ==========================================================
  Future<void> _handleSignOut() async {
    await _authProvider.handleSignOut();
    await Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => LoginPage()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // --- APP BAR NAVIGATION ---
      appBar: AppBar(
        backgroundColor: ColorConstants.primaryColor,
        title: const Text(
          "Wellness Chat",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          // ==========================================================
          // 4. MODULE NAVIGATION MENU (The 3-Dots)
          // This Popup Menu serves as the gateway to the 'Wellness'
          // features of the ecosystem (Tracker, Calendar, Breathing).
          // ==========================================================
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) async {
              // --- NAVIGATION ROUTING ---
              if (value == 'tracker') {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const MoodTrackerPage()));
              }
              if (value == 'calendar') {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const AppointmentPage()));
              } else if (value == 'breathing') {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const BreathingPage()));
              } else if (value == 'history') {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const MoodHistoryPage()));
              } else if (value == 'meds') {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const MedicationPage()));
              } else if (value == 'logout') {
                // --- SECURE SIGNOUT ---
                // 1. Force Firebase to sign out directly
                await FirebaseAuth.instance.signOut();

                // 2. Clear stack and go to Login Page
                if (context.mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (context) => const LoginPage()),
                    (route) => false,
                  );
                }
              }
            },
            // --- MENU UI CONSTRUCTION ---
            itemBuilder: (BuildContext context) {
              return [
                const PopupMenuItem(
                  value: 'calendar',
                  child: Row(
                    children: [
                      Icon(Icons.calendar_month, color: Colors.teal),
                      SizedBox(width: 10),
                      Text("Appointments"),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'breathing',
                  child: Row(
                    children: [
                      Icon(Icons.spa, color: Colors.teal),
                      SizedBox(width: 10),
                      Text("Breathing Exercise"),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'tracker',
                  child: Row(
                    children: [
                      Icon(Icons.sentiment_satisfied_alt, color: Colors.teal),
                      SizedBox(width: 10),
                      Text("Track Mood")
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'history',
                  child: Row(
                    children: [
                      Icon(Icons.history, color: Colors.teal),
                      SizedBox(width: 10),
                      Text("View History"),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'meds',
                  child: Row(children: [
                    Icon(Icons.medication, color: Colors.teal),
                    SizedBox(width: 10),
                    Text("Medications")
                  ]),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: 'logout',
                  child: Row(
                    children: [
                      Icon(Icons.logout, color: Colors.red),
                      SizedBox(width: 10),
                      Text("Logout"),
                    ],
                  ),
                ),
              ];
            },
          ),
        ],
      ),

      // ==========================================================
      // 5. SOS EMERGENCY FEATURE
      // A floating action button that uses 'url_launcher' to
      // trigger the phone's native dialer for emergencies.
      // ==========================================================
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final Uri url = Uri.parse('tel:999'); // Local emergency number
          if (!await launchUrl(url)) {
            debugPrint('Could not launch SOS');
          }
        },
        backgroundColor: Colors.redAccent,
        icon: const Icon(Icons.phone_in_talk, color: Colors.white),
        label: const Text("SOS",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),

      // --- MAIN BODY CONTENT ---
      body: Stack(
        children: [
          Column(
            children: [
              _buildSearchBar(),

              // ==========================================================
              // 6. WELCOME UI (User Engagement)
              // A gradient card to greet the user and prompt them to
              // check their mental health status.
              // ==========================================================
              Container(
                margin: const EdgeInsets.fromLTRB(16, 20, 16, 10),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      ColorConstants.primaryColor,
                      ColorConstants.secondaryColor.withOpacity(0.9),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("👋 Hi... Welcome Back!",
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text("How is your heart feeling today?",
                        style: TextStyle(color: Colors.white70, fontSize: 14)),
                  ],
                ),
              ),

              // ==========================================================
              // 7. EXTERNAL REPORT INTEGRATION
              // Opens an external PowerBI dashboard via URL Launcher
              // for advanced analytics viewing.
              // ==========================================================
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 15.0, vertical: 10.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "My Recent Moods",
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: ColorConstants.textColor),
                    ),
                    ElevatedButton.icon(
                      onPressed: () async {
                        final Uri url = Uri.parse('https://app.powerbi.com/');
                        if (!await launchUrl(url,
                            mode: LaunchMode.externalApplication)) {
                          debugPrint('Could not launch $url');
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ColorConstants.secondaryColor,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20)),
                      ),
                      icon: const Icon(Icons.analytics_outlined,
                          color: Colors.white, size: 18),
                      label: const Text("View Report",
                          style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ),

              // ==========================================================
              // 8. REAL-TIME CHAT LIST (StreamBuilder)
              // This is the core of the Chat Module.
              // - It listens to the Firestore 'users' collection.
              // - It updates INSTANTLY when data changes (Real-time).
              // - It handles the 'Loading' and 'Empty' states gracefully.
              // ==========================================================
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection(FirestoreConstants.pathUserCollection)
                      .limit(_limit)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasData) {
                      if ((snapshot.data?.docs.length ?? 0) > 0) {
                        return ListView.builder(
                          padding: const EdgeInsets.all(10),
                          itemBuilder: (context, index) =>
                              _buildItem(snapshot.data?.docs[index]),
                          itemCount: snapshot.data?.docs.length,
                        );
                      } else {
                        return Center(child: Text("No users found"));
                      }
                    } else {
                      return Center(child: CircularProgressIndicator());
                    }
                  },
                ),
              ),
            ],
          ),

          // Loading Spinner Overlay
          Positioned(
            child: _isLoading ? LoadingView() : const SizedBox.shrink(),
          )
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 40,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(Icons.search, color: ColorConstants.greyColor, size: 20),
          SizedBox(width: 5),
          Expanded(
            child: TextFormField(
              textInputAction: TextInputAction.search,
              controller: _searchBarController,
              onTapOutside: (_) {
                Utilities.closeKeyboard();
              },
              onChanged: (value) {
                // ==========================================================
                // 9. SEARCH DEBOUNCER
                // Waits 300ms after user stops typing to trigger the search.
                // This improves performance and reduces database reads.
                // ==========================================================
                _searchDebouncer.run(
                  () {
                    if (value.isNotEmpty) {
                      _btnClearController.add(true);
                      setState(() {
                        _textSearch = value;
                      });
                    } else {
                      _btnClearController.add(false);
                      setState(() {
                        _textSearch = "";
                      });
                    }
                  },
                );
              },
              decoration: InputDecoration.collapsed(
                hintText: 'Search by nickname (type exactly case sensitive)',
                hintStyle:
                    TextStyle(fontSize: 13, color: ColorConstants.greyColor),
              ),
              style: TextStyle(fontSize: 13),
            ),
          ),
          StreamBuilder<bool>(
            stream: _btnClearController.stream,
            builder: (_, snapshot) {
              return snapshot.data == true
                  ? GestureDetector(
                      onTap: () {
                        _searchBarController.clear();
                        _btnClearController.add(false);
                        setState(() {
                          _textSearch = "";
                        });
                      },
                      child: Icon(Icons.clear_rounded,
                          color: ColorConstants.greyColor, size: 20))
                  : SizedBox.shrink();
            },
          ),
        ],
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: ColorConstants.greyColor2,
      ),
      padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
      margin: EdgeInsets.fromLTRB(16, 8, 16, 8),
    );
  }

  // (Standard Popup Menu builder omitted for brevity - handled in AppBar actions)

  Widget _buildItem(DocumentSnapshot? document) {
    if (document != null) {
      final userChat = UserChat.fromDocument(document);
      // ==========================================================
      // 10. USER FILTER
      // We check if the user is the Current User.
      // We return 'SizedBox.shrink()' (hidden) if it matches, because
      // you cannot chat with yourself in this app.
      // ==========================================================
      if (userChat.id == _currentUserId) {
        return SizedBox.shrink();
      } else {
        return Container(
          child: TextButton(
            child: Row(
              children: [
                ClipOval(
                  child: userChat.photoUrl.isNotEmpty
                      ? Image.network(
                          userChat.photoUrl,
                          fit: BoxFit.cover,
                          width: 50,
                          height: 50,
                          loadingBuilder: (_, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return Container(
                              width: 50,
                              height: 50,
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: ColorConstants.themeColor,
                                  value: loadingProgress.expectedTotalBytes !=
                                          null
                                      ? loadingProgress.cumulativeBytesLoaded /
                                          loadingProgress.expectedTotalBytes!
                                      : null,
                                ),
                              ),
                            );
                          },
                          errorBuilder: (context, object, stackTrace) {
                            return Icon(
                              Icons.account_circle,
                              size: 50,
                              color: ColorConstants.greyColor,
                            );
                          },
                        )
                      : Icon(
                          Icons.account_circle,
                          size: 50,
                          color: ColorConstants.greyColor,
                        ),
                ),
                Flexible(
                  child: Container(
                    child: Column(
                      children: [
                        Container(
                          child: Text(
                            '${userChat.nickname}',
                            maxLines: 1,
                            style:
                                TextStyle(color: ColorConstants.primaryColor),
                          ),
                          alignment: Alignment.centerLeft,
                          margin: EdgeInsets.fromLTRB(10, 0, 0, 5),
                        ),
                      ],
                    ),
                    margin: EdgeInsets.only(left: 20),
                  ),
                ),
              ],
            ),
            onPressed: () {
              if (Utilities.isKeyboardShowing(context)) {
                Utilities.closeKeyboard();
              }
              // Navigate to the individual Chat Screen
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatPage(
                    arguments: ChatPageArguments(
                      peerId: userChat.id,
                      peerAvatar: userChat.photoUrl,
                      peerNickname: userChat.nickname,
                    ),
                  ),
                ),
              );
            },
            style: ButtonStyle(
              backgroundColor:
                  WidgetStateProperty.all<Color>(ColorConstants.greyColor2),
              shape: WidgetStateProperty.all<OutlinedBorder>(
                RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(10)),
                ),
              ),
            ),
          ),
          margin: EdgeInsets.only(bottom: 10, left: 5, right: 5),
        );
      }
    } else {
      return SizedBox.shrink();
    }
  }

  @override
  void dispose() {
    _btnClearController.close();
    _searchBarController.dispose();
    _listScrollController
      ..removeListener(_scrollListener)
      ..dispose();
    super.dispose();
  }
}
