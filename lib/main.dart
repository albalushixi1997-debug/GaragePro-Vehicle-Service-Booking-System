
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Temporary application data.
// We will connect Firebase after testing the application.
List<Map<String, String>> customers = [];
List<Map<String, String>> vehicles = [];
List<Map<String, dynamic>> bookings = [];

String currentUserName = '';
String currentUserEmail = '';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const GaragePro());
}

class GaragePro extends StatelessWidget {
  const GaragePro({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'GaragePro',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1565C0),
        ),
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}

// ---------------- LOGIN SCREEN ----------------

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  Future<void> login() async {
    String email = emailController.text.trim();
    String password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      showMessage(context, 'Please enter email and password.');
      return;
    }

    try {
      UserCredential userCredential =
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (!mounted) return;

      // Administrator login
      if (email == 'admin@garagepro.com') {
        currentUserName = 'Administrator';
        currentUserEmail = email;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const AdminDashboard(),
          ),
        );
        return;
      }

      // Customer login
      DocumentSnapshot customer = await FirebaseFirestore.instance
          .collection('customers')
          .doc(userCredential.user!.uid)
          .get();

      if (!mounted) return;

      if (customer.exists) {
        currentUserName = customer['name'];
        currentUserEmail = email;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const CustomerDashboard(),
          ),
        );
      } else {
        showMessage(context, 'Customer profile not found.');
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      showMessage(context, e.message ?? 'Login failed.');
    } catch (e) {
      if (!mounted) return;
      showMessage(context, 'Something went wrong.');
    }
  }





  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(
                  Icons.garage_rounded,
                  size: 80,
                  color: Color(0xFF1565C0),
                ),
                const SizedBox(height: 12),
                const Text(
                  'GaragePro',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Vehicle Service Booking System',
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 40),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Welcome Back',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Sign in to continue'),
                ),
                const SizedBox(height: 28),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Email Address',
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: login,
                    child: const Text(
                      'LOGIN',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const RegisterScreen(),
                      ),
                    );
                  },
                  child: const Text(
                    "Don't have an account? Register",
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------- REGISTER SCREEN ----------------

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  Future<void> register() async {
    String name = nameController.text.trim();
    String email = emailController.text.trim();
    String phone = phoneController.text.trim();
    String password = passwordController.text.trim();

    if (name.isEmpty ||
        email.isEmpty ||
        phone.isEmpty ||
        password.isEmpty) {
      showMessage(context, 'Please fill in all fields.');
      return;
    }

    if (!email.contains('@') || !email.contains('.')) {
      showMessage(context, 'Please enter a valid email address.');
      return;
    }

    if (password.length < 6) {
      showMessage(context, 'Password must be at least 6 characters.');
      return;
    }

    for (var customer in customers) {
      if (customer['email'] == email) {
        showMessage(context, 'This email is already registered.');
        return;
      }
    }

    try {
      UserCredential userCredential =
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await FirebaseFirestore.instance
          .collection('customers')
          .doc(userCredential.user!.uid)
          .set({
        'name': name,
        'email': email,
        'phone': phone,
      });

      if (!mounted) return;
      showMessage(context, 'Registration successful. Please log in.');
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      showMessage(context, e.message ?? 'Registration failed.');
    } catch (e) {
      if (!mounted) return;
      showMessage(context, 'Something went wrong. Please try again.');
    }
  }

  void resetFields() {
    nameController.clear();
    emailController.clear();
    phoneController.clear();
    passwordController.clear();
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Account'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 20),
              const Icon(
                Icons.person_add,
                size: 65,
                color: Color(0xFF1565C0),
              ),
              const SizedBox(height: 15),
              const Text(
                'Create Your Account',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 25),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email Address',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.email),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.phone),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock),
                ),
              ),
              const SizedBox(height: 25),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: register,
                  child: const Text('REGISTER'),
                ),
              ),
              TextButton(
                onPressed: resetFields,
                child: const Text('RESET FIELDS'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------- CUSTOMER DASHBOARD ----------------

class CustomerDashboard extends StatelessWidget {
  const CustomerDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('GaragePro'),
        actions: [
          IconButton(
            onPressed: closeApplication,
            icon: const Icon(Icons.exit_to_app),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              'Welcome, $currentUserName',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 25),
            dashboardButton(
              context,
              'My Vehicles',
              Icons.directions_car,
              const VehiclesScreen(),
            ),
            dashboardButton(
              context,
              'Book a Service',
              Icons.build,
              const BookingScreen(),
            ),
            dashboardButton(
              context,
              'My Bookings',
              Icons.calendar_month,
              const MyBookingsScreen(),
            ),
            dashboardButton(
              context,
              'My Profile',
              Icons.person,
              const ProfileScreen(),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const LoginScreen(),
                  ),
                );
              },
              child: const Text('LOGOUT'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------- VEHICLE MANAGEMENT ----------------


class VehiclesScreen extends StatefulWidget {
  const VehiclesScreen({super.key});

  @override
  State<VehiclesScreen> createState() => _VehiclesScreenState();
}

class _VehiclesScreenState extends State<VehiclesScreen> {
  final makeController = TextEditingController();
  final modelController = TextEditingController();
  final plateController = TextEditingController();

  String? editingVehicleId;

  void resetFields() {
    makeController.clear();
    modelController.clear();
    plateController.clear();
    editingVehicleId = null;
  }

  Future<void> saveVehicle() async {
    String make = makeController.text.trim();
    String model = modelController.text.trim();
    String plate = plateController.text.trim();

    if (make.isEmpty || model.isEmpty || plate.isEmpty) {
      showMessage(context, 'Please fill in all vehicle fields.');
      return;
    }

    try {
      String userId = FirebaseAuth.instance.currentUser!.uid;

      Map<String, dynamic> vehicle = {
        'make': make,
        'model': model,
        'plate': plate,
        'ownerId': userId,
      };

      if (editingVehicleId == null) {
        await FirebaseFirestore.instance
            .collection('vehicles')
            .add(vehicle);
      } else {
        await FirebaseFirestore.instance
            .collection('vehicles')
            .doc(editingVehicleId)
            .update(vehicle);
      }

      if (!mounted) return;

      setState(() {
        resetFields();
      });

      showMessage(
        context,
        'Vehicle saved successfully.',
      );
    } catch (e) {
      if (!mounted) return;
      showMessage(context, 'Vehicle save failed: $e');
    }
  }

  @override
  void dispose() {
    makeController.dispose();
    modelController.dispose();
    plateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('My Vehicles')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: makeController,
              decoration: const InputDecoration(
                labelText: 'Vehicle Make',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: modelController,
              decoration: const InputDecoration(
                labelText: 'Vehicle Model',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: plateController,
              decoration: const InputDecoration(
                labelText: 'Registration Number',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: saveVehicle,
                child: Text(
                  editingVehicleId == null
                      ? 'ADD VEHICLE'
                      : 'UPDATE VEHICLE',
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                setState(resetFields);
              },
              child: const Text('RESET FIELDS'),
            ),
            const Divider(),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('vehicles')
                    .where('ownerId', isEqualTo: userId)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text('Error loading vehicles.'),
                    );
                  }

                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  final myVehicles = snapshot.data!.docs;

                  if (myVehicles.isEmpty) {
                    return const Center(
                      child: Text('No vehicles added yet.'),
                    );
                  }

                  return ListView.builder(
                    itemCount: myVehicles.length,
                    itemBuilder: (context, index) {
                      final vehicle = myVehicles[index];
                      final data =
                      vehicle.data() as Map<String, dynamic>;

                      return Card(
                        child: ListTile(
                          title: Text(
                            '${data['make']} ${data['model']}',
                          ),
                          subtitle: Text(
                            'Registration: ${data['plate']}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit),
                                onPressed: () {
                                  makeController.text =
                                      data['make'] ?? '';
                                  modelController.text =
                                      data['model'] ?? '';
                                  plateController.text =
                                      data['plate'] ?? '';

                                  setState(() {
                                    editingVehicleId = vehicle.id;
                                  });
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete),
                                onPressed: () async {
                                  try {
                                    await vehicle.reference.delete();

                                    if (!context.mounted) return;

                                    showMessage(
                                      context,
                                      'Vehicle deleted successfully.',
                                    );
                                  } catch (e) {
                                    if (!context.mounted) return;

                                    showMessage(
                                      context,
                                      'Vehicle delete failed: $e',
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}


// ---------------- SERVICE BOOKING ----------------

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  Set<String> selectedServices = {};

  final Map<String, double> servicePrices = {
    'Oil Change': 15.0,
    'General Service': 25.0,
    'Brake Repair': 40.0,
    'Engine Repair': 80.0,
  };

  double get totalAmount {
    return selectedServices.fold(
      0.0,
          (total, service) => total + (servicePrices[service] ?? 0.0),
    );
  }

  void resetFields() {
    setState(() {
      selectedServices.clear();
    });
  }

  Future<void> confirmBooking() async {
    if (selectedServices.isEmpty) {
      showMessage(context, 'Please select at least one service.');
      return;
    }

    try {
      String userId = FirebaseAuth.instance.currentUser!.uid;

      Map<String, dynamic> bookingData = {
        'userId': userId,
        'customer': currentUserName,
        'email': currentUserEmail,
        'service': selectedServices.join(', '),
        'total': totalAmount,
        'status': 'Pending',
        'createdAt': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance
          .collection('bookings')
          .add(bookingData);

      if (!mounted) return;

      bookings.add(bookingData);

      showMessage(context, 'Booking created successfully.');
      resetFields();
    } catch (e) {
      if (!mounted) return;
      showMessage(context, 'Booking failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Book a Service')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: [
            const Text(
              'Select a Service',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 15),
            const Text(
              'Select Services',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            ...servicePrices.entries.map((service) {
              return CheckboxListTile(
                title: Text(service.key),
                subtitle: Text('${service.value.toStringAsFixed(2)} OMR'),
                value: selectedServices.contains(service.key),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: (checked) {
                  setState(() {
                    if (checked == true) {
                      selectedServices.add(service.key);
                    } else {
                      selectedServices.remove(service.key);
                    }
                  });
                },
              );
            }),
            const SizedBox(height: 20),

            const SizedBox(height: 25),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Text(
                      'Selected Services: ${selectedServices.length}',
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Total Amount: ${totalAmount.toStringAsFixed(2)} OMR',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Calculation: Sum of all selected service prices',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: confirmBooking,
                child: const Text('CONFIRM BOOKING'),
              ),
            ),
            TextButton(
              onPressed: resetFields,
              child: const Text('RESET FIELDS'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------- CUSTOMER BOOKINGS ----------------


class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('My Bookings')),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .where('userId', isEqualTo: userId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Error loading bookings.'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final myBookings = snapshot.data!.docs;

          if (myBookings.isEmpty) {
            return const Center(
              child: Text('You have no bookings yet.'),
            );
          }

          return ListView.builder(
            itemCount: myBookings.length,
            itemBuilder: (context, index) {
              final booking = myBookings[index];
              final data = booking.data() as Map<String, dynamic>;

              return Card(
                margin: const EdgeInsets.all(10),
                child: ListTile(
                  title: Text(data['service'] ?? ''),
                  subtitle: Text(
                    'Total: ${(data['total'] ?? 0).toStringAsFixed(2)} OMR\n'
                        'Status: ${data['status'] ?? 'Pending'}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () async {
                      try {
                        await booking.reference.delete();

                        if (!context.mounted) return;

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Booking deleted successfully.'),
                          ),
                        );
                      } catch (e) {
                        if (!context.mounted) return;

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Delete failed: $e'),
                          ),
                        );
                      }
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}


// ---------------- CUSTOMER PROFILE ----------------

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final customer = customers.firstWhere(
          (item) => item['email'] == currentUserEmail,
      orElse: () => {},
    );

    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Name: ${customer['name'] ?? currentUserName}'),
            const SizedBox(height: 12),
            Text('Email: $currentUserEmail'),
            const SizedBox(height: 12),
            Text('Phone: ${customer['phone'] ?? 'Not available'}'),
          ],
        ),
      ),
    );
  }
}

// ---------------- ADMIN DASHBOARD ----------------

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('GaragePro Admin'),
        actions: [
          IconButton(
            onPressed: closeApplication,
            icon: const Icon(Icons.exit_to_app),
            tooltip: 'Close application',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: [
            const Text(
              'Administrator Dashboard',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 25),
            dashboardButton(
              context,
              'Manage Bookings',
              Icons.calendar_month,
              const AdminBookingsScreen(),
            ),
            dashboardButton(
              context,
              'View Customers',
              Icons.people,
              const CustomersScreen(),
            ),
            dashboardButton(
              context,
              'Reports',
              Icons.bar_chart,
              const ReportsScreen(),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const LoginScreen(),
                  ),
                );
              },
              child: const Text('LOGOUT'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------- ADMIN BOOKING MANAGEMENT ----------------


class AdminBookingsScreen extends StatefulWidget {
  const AdminBookingsScreen({super.key});

  @override
  State<AdminBookingsScreen> createState() =>
      _AdminBookingsScreenState();
}

class _AdminBookingsScreenState
    extends State<AdminBookingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Bookings'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Error loading bookings.'),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final allBookings = snapshot.data!.docs;

          if (allBookings.isEmpty) {
            return const Center(
              child: Text('No bookings available.'),
            );
          }

          return ListView.builder(
            itemCount: allBookings.length,
            itemBuilder: (context, index) {
              final booking = allBookings[index];
              final data =
              booking.data() as Map<String, dynamic>;

              return Card(
                margin: const EdgeInsets.all(10),
                child: ListTile(
                  title: Text(data['service'] ?? ''),
                  subtitle: Text(
                    'Customer: ${data['customer'] ?? ''}\n'
                        'Email: ${data['email'] ?? ''}\n'
                        'Total: ${(data['total'] ?? 0).toStringAsFixed(2)} OMR\n'
                        'Status: ${data['status'] ?? 'Pending'}',
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) async {
                      try {
                        if (value == 'Delete') {
                          await booking.reference.delete();
                        } else {
                          await booking.reference.update({
                            'status': value,
                          });
                        }

                        if (!context.mounted) return;

                        showMessage(
                          context,
                          value == 'Delete'
                              ? 'Booking deleted successfully.'
                              : 'Booking status updated successfully.',
                        );
                      } catch (e) {
                        if (!context.mounted) return;

                        showMessage(
                          context,
                          'Operation failed: $e',
                        );
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'Approved',
                        child: Text('Approve'),
                      ),
                      PopupMenuItem(
                        value: 'Completed',
                        child: Text('Mark Completed'),
                      ),
                      PopupMenuItem(
                        value: 'Cancelled',
                        child: Text('Cancel'),
                      ),
                      PopupMenuItem(
                        value: 'Delete',
                        child: Text('Delete'),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}


// ---------------- CUSTOMER LIST ----------------


class CustomersScreen extends StatelessWidget {
  const CustomersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registered Customers'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('customers')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Error loading customers.'),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final allCustomers = snapshot.data!.docs;

          if (allCustomers.isEmpty) {
            return const Center(
              child: Text('No customers registered yet.'),
            );
          }

          return ListView.builder(
            itemCount: allCustomers.length,
            itemBuilder: (context, index) {
              final customer = allCustomers[index];
              final data =
              customer.data() as Map<String, dynamic>;

              return Card(
                child: ListTile(
                  leading: const Icon(Icons.person),
                  title: Text(data['name'] ?? ''),
                  subtitle: Text(
                    '${data['email'] ?? ''}\n'
                        '${data['phone'] ?? ''}',
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}


// ---------------- ADMIN REPORTS ----------------


class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('System Reports'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .snapshots(),
        builder: (context, bookingSnapshot) {
          if (bookingSnapshot.hasError) {
            return const Center(
              child: Text('Error loading booking reports.'),
            );
          }

          if (bookingSnapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final allBookings = bookingSnapshot.data!.docs;

          double totalValue = 0;

          for (var booking in allBookings) {
            final data = booking.data() as Map<String, dynamic>;

            if (data['status'] != 'Cancelled') {
              totalValue +=
                  (data['total'] as num?)?.toDouble() ?? 0;
            }
          }

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('customers')
                .snapshots(),
            builder: (context, customerSnapshot) {
              if (customerSnapshot.hasError) {
                return const Center(
                  child: Text('Error loading customer reports.'),
                );
              }

              if (customerSnapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final customerCount =
                  customerSnapshot.data!.docs.length;

              return StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('vehicles')
                    .snapshots(),
                builder: (context, vehicleSnapshot) {
                  if (vehicleSnapshot.hasError) {
                    return const Center(
                      child: Text('Error loading vehicle reports.'),
                    );
                  }

                  if (vehicleSnapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  final vehicleCount =
                      vehicleSnapshot.data!.docs.length;

                  return Padding(
                    padding: const EdgeInsets.all(20),
                    child: ListView(
                      children: [
                        reportCard(
                          'Registered Customers',
                          customerCount.toString(),
                        ),
                        reportCard(
                          'Registered Vehicles',
                          vehicleCount.toString(),
                        ),
                        reportCard(
                          'Total Bookings',
                          allBookings.length.toString(),
                        ),
                        reportCard(
                          'Total Booking Value',
                          '${totalValue.toStringAsFixed(2)} OMR',
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Booking Records',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (allBookings.isEmpty)
                          const Text('No records available.')
                        else
                          ...allBookings.map((booking) {
                            final data = booking.data()
                            as Map<String, dynamic>;

                            return ListTile(
                              title: Text(data['service'] ?? ''),
                              subtitle: Text(
                                '${data['customer'] ?? ''} - '
                                    '${data['status'] ?? ''}',
                              ),
                              trailing: Text(
                                '${((data['total'] as num?) ?? 0).toStringAsFixed(2)} OMR',
                              ),
                            );
                          }),
                      ],
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}


// ---------------- SHARED DASHBOARD BUTTON ----------------

Widget dashboardButton(
    BuildContext context,
    String title,
    IconData icon,
    Widget screen,
    ) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        icon: Icon(icon),
        label: Text(title),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => screen,
            ),
          );
        },
      ),
    ),
  );
}

// ---------------- REPORT CARD ----------------

Widget reportCard(String title, String value) {
  return Card(
    child: ListTile(
      title: Text(title),
      trailing: Text(
        value,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  );
}

// ---------------- CLOSE APPLICATION ----------------

void closeApplication() {
  SystemNavigator.pop();
}
