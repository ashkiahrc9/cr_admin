// Updated Dashboard Overview
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../widgets/responsive_layout.dart';
import '../providers/rental_provider.dart';
import 'cars/cars_list.dart';
import 'clients/clients_list.dart';
import 'login_screen.dart';
import '../main.dart'; // To check isFirebaseConnected

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;

  // Use IndexedStack to keep pages alive when switching tabs
  final List<Widget> _pages = [
    const _DashboardOverview(),
    const CarManagementScreen(),
    const ClientManagementScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    bool isDesktop = ResponsiveLayout.isDesktop(context);

    return Scaffold(
      body: Row(
        children: [
          if (isDesktop) _buildNavigationRail(),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: isDesktop ? AppColors.background : null,
                borderRadius: isDesktop
                    ? const BorderRadius.only(topLeft: Radius.circular(40))
                    : null,
              ),
              child: IndexedStack(index: _selectedIndex, children: _pages),
            ),
          ),
        ],
      ),
      bottomNavigationBar: ResponsiveLayout.isMobile(context)
          ? Container(
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.5),
                    blurRadius: 20,
                  ),
                ],
              ),
              child: BottomNavigationBar(
                currentIndex: _selectedIndex > 2 ? 0 : _selectedIndex,
                onTap: (i) => setState(() => _selectedIndex = i),
                backgroundColor: AppColors.secondary,
                selectedItemColor: AppColors.primary,
                unselectedItemColor: Colors.grey,
                type: BottomNavigationBarType.fixed,
                showSelectedLabels: true,
                showUnselectedLabels: false,
                items: const [
                  BottomNavigationBarItem(
                    icon: Icon(Icons.grid_view_rounded),
                    label: 'Home',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.directions_car_filled_rounded),
                    label: 'Fleet',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.people_alt_rounded),
                    label: 'Clients',
                  ),
                ],
              ),
            )
          : null,
    );
  }

  Widget _buildNavigationRail() {
    return Container(
      width: 280,
      color: AppColors.background,
      child: Column(
        children: [
          const SizedBox(height: 60),
          _logo(),
          const SizedBox(height: 48),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  _navItem(0, 'Overview', Icons.grid_view_rounded),
                  _navItem(1, 'Inventory', Icons.directions_car_filled_rounded),
                  _navItem(2, 'Client Database', Icons.people_alt_rounded),
                ],
              ),
            ),
          ),
          _logoutTile(),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _logo() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.car_rental_rounded,
            color: Colors.white,
            size: 28,
          ),
        ),
        const SizedBox(width: 16),
        const Text(
          'CR-ADMIN',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _navItem(int index, String title, IconData icon) {
    bool isSelected = _selectedIndex == index;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => setState(() => _selectedIndex = index),
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary.withOpacity(0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: isSelected
                ? Border.all(color: AppColors.primary.withOpacity(0.3))
                : null,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
                size: 22,
              ),
              const SizedBox(width: 16),
              Text(
                title,
                style: TextStyle(
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.textSecondary,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _logoutTile() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: const Icon(Icons.logout_rounded, color: Colors.redAccent),
        title: const Text(
          'Sign Out',
          style: TextStyle(
            color: Colors.redAccent,
            fontWeight: FontWeight.bold,
          ),
        ),
        onTap: () {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const LoginScreen()),
          );
        },
      ),
    );
  }
}

class _DashboardOverview extends StatelessWidget {
  const _DashboardOverview({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Command Center'),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          const SizedBox(width: 12),
          const CircleAvatar(
            backgroundColor: AppColors.primary,
            child: Icon(Icons.person, color: Colors.white),
          ),
          const SizedBox(width: 24),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildGreeting(),
            const SizedBox(height: 48),
            _statsGrid(context),
            const SizedBox(height: 48),
            Row(
              children: [
                Expanded(flex: 2, child: _recentActivity()),
                if (ResponsiveLayout.isDesktop(context)) ...[
                  const SizedBox(width: 32),
                  Expanded(child: _quickActions()),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGreeting() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Dashboard Overview',
          style: GoogleFonts.outfit(fontSize: 40, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Row(
          children: [
            Text(
              'Real-time fleet performance and tracking.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
            ),
          ],
        ),
      ],
    );
  }

  Widget _connectionBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isFirebaseConnected
            ? Colors.green.withOpacity(0.1)
            : Colors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isFirebaseConnected
              ? Colors.green.withOpacity(0.5)
              : Colors.orange.withOpacity(0.5),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isFirebaseConnected
                ? Icons.cloud_done_rounded
                : Icons.cloud_off_rounded,
            size: 16,
            color: isFirebaseConnected ? Colors.green : Colors.orange,
          ),
          const SizedBox(width: 8),
          Text(
            isFirebaseConnected ? 'Firebase Live' : 'Demo Mode',
            style: TextStyle(
              color: isFirebaseConnected ? Colors.green : Colors.orange,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statsGrid(BuildContext context) {
    int crossAxis = ResponsiveLayout.isMobile(context)
        ? 1
        : (ResponsiveLayout.isTablet(context) ? 2 : 4);
    return GridView.count(
      crossAxisCount: crossAxis,
      crossAxisSpacing: 24,
      mainAxisSpacing: 24,
      shrinkWrap: true,
      childAspectRatio: 1.6,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _statStreamCard(
          context,
          'Total Fleet',
          'cars',
          Icons.directions_car_rounded,
          Colors.blue,
        ),
        _statStreamCard(
          context,
          'Registered Clients',
          'clients',
          Icons.people_rounded,
          Colors.orange,
        ),
        _revenueStreamCard(context),
        _betterStatCard(
          'System Health',
          '100%',
          Icons.bolt_rounded,
          Colors.purple,
        ),
      ],
    );
  }

  Widget _revenueStreamCard(BuildContext context) {
    return Consumer<RentalProvider>(
      builder: (context, provider, _) {
        if (!isFirebaseConnected) {
          return _betterStatCard(
            'Total Revenue',
            '₱${provider.totalRevenue.toStringAsFixed(2)}',
            Icons.payments_rounded,
            Colors.green,
          );
        }

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('rentals').snapshots(),
          builder: (context, snapshot) {
            double total = 0;
            if (snapshot.hasData) {
              for (var doc in snapshot.data!.docs) {
                final data = doc.data() as Map<String, dynamic>;
                total += (data['total_price'] ?? 0).toDouble();
              }
            }

            // Add local mock rentals if not in firebase
            // Note: In typical apps we'd just trust the DB, but for this hybrid demo
            // we might want to sum both or just trust DB if live.
            // Let's just trust DB if live for simplicity.

            return _betterStatCard(
              'Total Revenue',
              '₱${total.toStringAsFixed(2)}',
              Icons.payments_rounded,
              Colors.green,
            );
          },
        );
      },
    );
  }

  Widget _statStreamCard(
    BuildContext context,
    String label,
    String collection,
    IconData icon,
    Color color,
  ) {
    return Consumer<RentalProvider>(
      builder: (context, provider, _) {
        if (!isFirebaseConnected) {
          String value = '0';
          if (collection == 'cars') value = provider.cars.length.toString();
          if (collection == 'clients')
            value = provider.clients.length.toString();
          return _betterStatCard(label, value, icon, color);
        }

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection(collection).snapshots(),
          builder: (context, snapshot) {
            // Fuzzy Deduplication for accurate count
            final Map<String, dynamic> uniqueEntries = {};

            if (snapshot.hasData) {
              for (var doc in snapshot.data!.docs) {
                final data = doc.data() as Map<String, dynamic>;
                String key = doc.id;
                if (collection == 'clients') {
                  key = '${data['name'] ?? ''}_${data['email'] ?? ''}'
                      .toLowerCase();
                } else if (collection == 'cars') {
                  key = (data['name'] ?? '').toString().toLowerCase();
                }
                uniqueEntries[key] = data;
              }
            }

            int count = uniqueEntries.length;

            // Add unique demo items
            if (collection == 'cars') {
              for (var c in provider.cars) {
                if (!uniqueEntries.containsKey(c.name.toLowerCase())) {
                  count++;
                  uniqueEntries[c.name.toLowerCase()] = c;
                }
              }
            } else if (collection == 'clients') {
              for (var c in provider.clients) {
                final key = '${c.name}_${c.email}'.toLowerCase();
                if (!uniqueEntries.containsKey(key)) {
                  count++;
                  uniqueEntries[key] = c;
                }
              }
            }

            return _betterStatCard(label, count.toString(), icon, color);
          },
        );
      },
    );
  }

  Widget _betterStatCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
        gradient: LinearGradient(
          colors: [AppColors.cardBg, AppColors.cardBg.withOpacity(0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Icon(icon, color: color, size: 28),
            ],
          ),
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _recentActivity() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'System Logs',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Center(
              child: Column(
                children: [
                  Icon(
                    Icons.history_rounded,
                    size: 48,
                    color: Colors.white.withOpacity(0.1),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'No recent activity logs available.',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _quickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Admin Tools',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 20),
        _actionBtn('Generate Reports', Icons.summarize_rounded),
        _actionBtn('Broadcast Bulletin', Icons.campaign_rounded),
        _actionBtn('System Settings', Icons.settings_rounded),
      ],
    );
  }

  Widget _actionBtn(String label, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {},
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.white.withOpacity(0.1)),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: AppColors.textSecondary),
              const SizedBox(width: 16),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}
