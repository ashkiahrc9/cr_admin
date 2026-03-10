import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../models/car.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_layout.dart';
import '../../providers/rental_provider.dart';
import '../../models/rental.dart';
import '../../main.dart';

class CarManagementScreen extends StatefulWidget {
  const CarManagementScreen({Key? key}) : super(key: key);

  @override
  State<CarManagementScreen> createState() => _CarManagementScreenState();
}

class _CarManagementScreenState extends State<CarManagementScreen> {
  @override
  Widget build(BuildContext context) {
    final rentalProvider = Provider.of<RentalProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [const Text('Car Inventory Management')],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_car_fab', // Added unique tag
        onPressed: () => _showAddCarDialog(context),
        label: const Text('Add New Car'),
        icon: const Icon(Icons.add_rounded),
        backgroundColor: AppColors.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      body: !isFirebaseConnected
          ? _buildGenericList(
              rentalProvider.cars,
              rentalProvider,
            ) // Use provider list
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('cars')
                  .orderBy('dateAdded', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                // Merge approach with deduplication by ID and Name (fuzzy cleanup)
                List<CarModel> firebaseCars = [];
                if (snapshot.hasData) {
                  firebaseCars = snapshot.data!.docs
                      .map((doc) => CarModel.fromFirestore(doc))
                      .toList();
                }

                final firebaseIds = firebaseCars.map((c) => c.id).toSet();
                final firebaseNames = firebaseCars
                    .map((c) => c.name.toLowerCase())
                    .toSet();

                // Deduplicate firebase list itself (to hide mess)
                final Map<String, CarModel> uniqueFirebase = {};
                for (var c in firebaseCars) {
                  uniqueFirebase[c.name.toLowerCase()] = c;
                }

                final demoClients = rentalProvider.cars.where((c) {
                  return !firebaseIds.contains(c.id) &&
                      !firebaseNames.contains(c.name.toLowerCase());
                }).toList();

                final allCars = [...uniqueFirebase.values, ...demoClients];

                if (allCars.isEmpty) return _buildEmptyState();

                return ResponsiveLayout(
                  mobile: _buildGenericList(allCars, rentalProvider),
                  tablet: _buildGenericGrid(allCars, 2, rentalProvider),
                  desktop: _buildGenericGrid(allCars, 4, rentalProvider),
                );
              },
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: 120,
            width: 120,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.directions_car_outlined,
              size: 64,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Inventory is empty.',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const Text(
            'Start adding cars to your fleet.',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildGenericList(List<CarModel> cars, RentalProvider provider) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: cars.length,
      itemBuilder: (context, index) {
        final car = cars[index];
        // Match by ID instead of instance equality
        final localIndex = provider.cars.indexWhere((c) => c.id == car.id);

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _CarCard(
            car: car,
            onUpdate: (updated) {
              if (localIndex != -1) provider.updateCar(localIndex, updated);
            },
            onDelete: () {
              if (localIndex != -1) provider.deleteCar(localIndex);
            },
          ),
        );
      },
    );
  }

  Widget _buildGenericGrid(
    List<CarModel> cars,
    int crossAxisCount,
    RentalProvider provider,
  ) {
    return GridView.builder(
      padding: const EdgeInsets.all(24),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 20,
        mainAxisSpacing: 20,
        childAspectRatio: 0.75,
      ),
      itemCount: cars.length,
      itemBuilder: (context, index) {
        final car = cars[index];
        // Match by ID instead of instance equality
        final localIndex = provider.cars.indexWhere((c) => c.id == car.id);

        return _CarCard(
          car: car,
          onUpdate: (updated) {
            if (localIndex != -1) provider.updateCar(localIndex, updated);
          },
          onDelete: () {
            if (localIndex != -1) provider.deleteCar(localIndex);
          },
        );
      },
    );
  }

  void _showAddCarDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _CarFormDialog(
        onSave: (newCar) {
          Provider.of<RentalProvider>(context, listen: false).addCar(newCar);
        },
      ),
    );
  }
}

class _CarCard extends StatelessWidget {
  final CarModel car;
  final Function(CarModel)? onUpdate;
  final VoidCallback? onDelete;

  const _CarCard({required this.car, this.onUpdate, this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: Colors.white.withOpacity(0.05)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: const BoxDecoration(gradient: AppColors.cardGradient),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 1.8,
              child: Container(
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  image: car.imageUrl != null
                      ? DecorationImage(
                          image: NetworkImage(car.imageUrl!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: Stack(
                  children: [
                    if (car.imageUrl == null)
                      Center(
                        child: Icon(
                          Icons.car_repair_rounded,
                          size: 80,
                          color: Colors.white.withOpacity(0.3),
                        ),
                      ),
                    Positioned(
                      top: 16,
                      right: 16,
                      child: _badge(car.availabilityStatus),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    car.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      height: 1.2,
                    ),
                  ),
                  Text(
                    '${car.brand} • ${car.model}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _specIcon(Icons.event_seat_rounded, car.seats.toString()),
                      const SizedBox(width: 12),
                      _specIcon(
                        Icons.settings_input_component_rounded,
                        car.transmission[0],
                      ),
                      const SizedBox(width: 12),
                      _specIcon(
                        Icons.electric_bolt_rounded,
                        car.fuelType == 'Electric' ? 'EV' : 'GAS',
                      ),
                    ],
                  ),
                  const Divider(height: 32, thickness: 0.5, color: Colors.grey),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'DAILY RATE',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey,
                              letterSpacing: 1,
                            ),
                          ),
                          Text(
                            '₱${car.rentRate.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.accent,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.edit_rounded,
                                size: 18,
                                color: Colors.blueAccent,
                              ),
                              onPressed: () => _showEditDialog(context),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_rounded,
                                size: 18,
                                color: Colors.redAccent,
                              ),
                              onPressed: () => _deleteCar(context),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: car.availabilityStatus == 'Available'
                          ? () => _showRentalDialog(context)
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: car.availabilityStatus == 'Available'
                            ? AppColors.primary
                            : Colors.grey.withOpacity(0.3),
                        foregroundColor: car.availabilityStatus == 'Available'
                            ? Colors.white
                            : Colors.white54,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: car.availabilityStatus == 'Available'
                            ? 4
                            : 0,
                      ),
                      child: Text(
                        car.availabilityStatus == 'Available'
                            ? 'Rent This Car'
                            : 'Currently Rented',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showRentalDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _RentalFlowDialog(car: car),
    );
  }

  Widget _specIcon(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppColors.primary),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 11, color: Colors.white70)),
      ],
    );
  }

  Widget _badge(String status) {
    Color color = Colors.green;
    if (status == 'Rented') color = Colors.orange;
    if (status == 'Maintenance') color = Colors.red;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(50),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  void _showEditDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => _CarFormDialog(car: car, onSave: onUpdate),
    );
  }

  void _deleteCar(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirm Deletion'),
        content: Text(
          'Are you sure you want to remove the ${car.name}? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (isFirebaseConnected) {
                FirebaseFirestore.instance
                    .collection('cars')
                    .doc(car.id)
                    .delete();
              }
              if (onDelete != null) onDelete!();
              Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _CarFormDialog extends StatefulWidget {
  final CarModel? car;
  final Function(CarModel)? onSave;

  const _CarFormDialog({this.car, this.onSave});

  @override
  State<_CarFormDialog> createState() => _CarFormDialogState();
}

class _CarFormDialogState extends State<_CarFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _brandController;
  late TextEditingController _modelController;
  late TextEditingController _yearController;
  late TextEditingController _rentRateController;
  late TextEditingController _seatsController;
  late TextEditingController _doorsController;
  late TextEditingController _penaltyRateController;

  String _transmission = 'Automatic';
  String _fuelType = 'Gas';
  String _status = 'Available';
  bool _ac = true;
  bool _bluetooth = true;
  bool _gps = true;
  String _vehicleType = 'SUV';
  List<String> _maintenanceHistory = [];
  final _maintenanceController = TextEditingController();
  String? _pickedImagePath;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.car?.name ?? '');
    _brandController = TextEditingController(text: widget.car?.brand ?? '');
    _modelController = TextEditingController(text: widget.car?.model ?? '');
    _yearController = TextEditingController(
      text: widget.car?.year.toString() ?? '2024',
    );
    _rentRateController = TextEditingController(
      text: widget.car?.rentRate.toString() ?? '',
    );
    _seatsController = TextEditingController(
      text: widget.car?.seats.toString() ?? '5',
    );
    _doorsController = TextEditingController(
      text: widget.car?.doors.toString() ?? '4',
    );
    _penaltyRateController = TextEditingController(
      text: widget.car?.penaltyRate.toString() ?? '0',
    );
    _pickedImagePath = widget.car?.imageUrl;

    if (widget.car != null) {
      _transmission = widget.car!.transmission;
      _fuelType = widget.car!.fuelType;
      _status = widget.car!.availabilityStatus;
      _ac = widget.car!.hasAC;
      _bluetooth = widget.car!.hasBluetooth;
      _gps = widget.car!.hasGPS;
      _vehicleType = widget.car!.vehicleType;
      _maintenanceHistory = List.from(widget.car!.maintenanceHistory);
    }
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() => _pickedImagePath = image.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.background,
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      child: Container(
        padding: const EdgeInsets.all(32),
        width: ResponsiveLayout.isMobile(context) ? double.infinity : 650,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.car == null
                          ? 'Vehicle Registration'
                          : 'Edit Fleet Details',
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Center(
                  child: GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      width: 200,
                      height: 120,
                      decoration: BoxDecoration(
                        color: AppColors.cardBg,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.1),
                        ),
                        image: _pickedImagePath != null
                            ? DecorationImage(
                                image: NetworkImage(_pickedImagePath!),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: _pickedImagePath == null
                          ? const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_photo_alternate_rounded,
                                  color: AppColors.primary,
                                  size: 40,
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Add Car Photo',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _field(
                  'Car Name (e.g. Tesla Model S)',
                  _nameController,
                  Icons.label_important_rounded,
                ),
                _dropdown(
                  'Vehicle Category',
                  [
                    'SUV',
                    'Sedan',
                    'Hatchback',
                    'Pickup',
                    'Van',
                    'Sports Car',
                    'Luxury',
                  ],
                  _vehicleType,
                  (v) => setState(() => _vehicleType = v!),
                ),
                Row(
                  children: [
                    Expanded(
                      child: _field(
                        'Brand',
                        _brandController,
                        Icons.business_rounded,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _field(
                        'Model',
                        _modelController,
                        Icons.model_training_rounded,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: _field(
                        'Year',
                        _yearController,
                        Icons.calendar_month_rounded,
                        isNum: true,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _field(
                        'Daily Rent (₱)',
                        _rentRateController,
                        Icons.payments_rounded,
                        isNum: true,
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Performance & Specs',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: _dropdown(
                        'Transmission',
                        ['Automatic', 'Manual'],
                        _transmission,
                        (v) => setState(() => _transmission = v!),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _dropdown(
                        'Fuel Type',
                        ['Gas', 'Electric', 'Hybrid'],
                        _fuelType,
                        (v) => setState(() => _fuelType = v!),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: _field(
                        'Seat Capacity',
                        _seatsController,
                        Icons.chair_rounded,
                        isNum: true,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _field(
                        'Door Count',
                        _doorsController,
                        Icons.door_front_door_rounded,
                        isNum: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Tech Package',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.primary,
                  ),
                ),
                Wrap(
                  spacing: 16,
                  children: [
                    _checkbox(
                      'Air Conditioning',
                      _ac,
                      (v) => setState(() => _ac = v!),
                    ),
                    _checkbox(
                      'Bluetooth',
                      _bluetooth,
                      (v) => setState(() => _bluetooth = v!),
                    ),
                    _checkbox(
                      'GPS Nav',
                      _gps,
                      (v) => setState(() => _gps = v!),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _dropdown(
                  'Fleet Status',
                  ['Available', 'Rented', 'Maintenance'],
                  _status,
                  (v) => setState(() => _status = v!),
                ),
                _field(
                  'Overdue Rate (₱/day)',
                  _penaltyRateController,
                  Icons.warning_amber_rounded,
                  isNum: true,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Maintenance History',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 12),
                ..._maintenanceHistory
                    .map(
                      (log) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.circle,
                              size: 6,
                              color: Colors.grey,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                log,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.white70,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                Row(
                  children: [
                    Expanded(
                      child: _field(
                        'Add maintenance log...',
                        _maintenanceController,
                        Icons.history_edu_rounded,
                        validate: (v) => null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(
                        Icons.add_circle_outline_rounded,
                        color: AppColors.primary,
                      ),
                      onPressed: () {
                        if (_maintenanceController.text.isNotEmpty) {
                          setState(() {
                            _maintenanceHistory.add(
                              '${DateTime.now().toString().substring(0, 10)}: ${_maintenanceController.text}',
                            );
                            _maintenanceController.clear();
                          });
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text('Discard'),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _submit,
                        child: Text(
                          widget.car == null
                              ? 'Register Vehicle'
                              : 'Save Inventory Changes',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController ctrl,
    IconData icon, {
    bool isNum = false,
    String? Function(String?)? validate,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: ctrl,
        keyboardType: isNum ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, size: 20, color: AppColors.primary),
        ),
        validator:
            validate ?? (v) => v!.isEmpty ? 'Field cannot be empty' : null,
      ),
    );
  }

  Widget _dropdown(
    String label,
    List<String> items,
    String value,
    Function(String?) onChange,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.cardBg.withOpacity(0.5),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              dropdownColor: AppColors.cardBg,
              items: items
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: onChange,
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _checkbox(String label, bool val, Function(bool?) onChange) {
    return InkWell(
      onTap: () => onChange(!val),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Checkbox(
            value: val,
            onChanged: onChange,
            activeColor: AppColors.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Text(label, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      final now = DateTime.now();
      final carData = CarModel(
        id: widget.car?.id ?? now.millisecondsSinceEpoch.toString(),
        name: _nameController.text,
        brand: _brandController.text,
        model: _modelController.text,
        year: int.parse(_yearController.text),
        rentRate: double.parse(_rentRateController.text),
        seats: int.parse(_seatsController.text),
        doors: int.parse(_doorsController.text),
        transmission: _transmission,
        fuelType: _fuelType,
        hasAC: _ac,
        hasBluetooth: _bluetooth,
        hasGPS: _gps,
        availabilityStatus: _status,
        penaltyRate: double.parse(_penaltyRateController.text),
        dateAdded: widget.car?.dateAdded ?? now,
        lastUpdated: now,
        vehicleType: _vehicleType,
        maintenanceHistory: _maintenanceHistory,
        imageUrl: _pickedImagePath,
      );

      if (isFirebaseConnected) {
        try {
          final dataMap = carData.toMap();
          if (widget.car == null) {
            FirebaseFirestore.instance
                .collection('cars')
                .doc(carData.id)
                .set(dataMap);
          } else {
            FirebaseFirestore.instance
                .collection('cars')
                .doc(widget.car!.id)
                .update(dataMap);
          }
        } catch (e) {
          debugPrint('Firestore write failed: $e');
        }
      }

      if (widget.onSave != null) widget.onSave!(carData);
      Navigator.pop(context);
    }
  }
}

class _RentalFlowDialog extends StatefulWidget {
  final CarModel car;
  const _RentalFlowDialog({Key? key, required this.car}) : super(key: key);

  @override
  State<_RentalFlowDialog> createState() => _RentalFlowDialogState();
}

class _RentalFlowDialogState extends State<_RentalFlowDialog> {
  int _currentStep = 1;

  // Step 1 Controllers & State
  final _clientNameController = TextEditingController();
  final _clientContactController = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;

  // Step 2 State
  bool _agreedToTerms = false;

  // Step 3 State
  String _paymentMethod = 'Cash';
  final _amountReceivedController = TextEditingController();
  double _change = 0;

  @override
  void initState() {
    super.initState();
    _amountReceivedController.addListener(_calculateChange);
  }

  void _calculateChange() {
    final received = double.tryParse(_amountReceivedController.text) ?? 0;
    setState(() {
      _change = received - _totalPrice;
    });
  }

  int get _totalDays {
    if (_startDate == null || _endDate == null) return 0;
    final diff = _endDate!.difference(_startDate!).inDays;
    // If start and end are same day, count as 1 day. Otherwise use difference.
    return diff <= 0 ? 1 : diff;
  }

  double get _totalPrice => _totalDays * widget.car.rentRate;

  @override
  void dispose() {
    _clientNameController.dispose();
    _clientContactController.dispose();
    _amountReceivedController.dispose();
    super.dispose();
  }

  void _nextStep() {
    setState(() => _currentStep++);
  }

  void _prevStep() {
    setState(() => _currentStep--);
  }

  void _showTermsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.secondary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Rental Terms & Conditions',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _termItem(
                  '1. Driver Qualification',
                  'The driver must be at least 21 years old and possess a valid driver\'s license.',
                ),
                _termItem(
                  '2. Vehicle Usage',
                  'The vehicle shall not be used for illegal acts, racing, or off-road driving.',
                ),
                _termItem(
                  '3. Fuel Policy',
                  'The vehicle must be returned with the same amount of fuel as when it was rented.',
                ),
                _termItem(
                  '4. Maintenance',
                  'The renter is responsible for reporting any mechanical issues immediately.',
                ),
                _termItem(
                  '5. Insurance',
                  'Standard insurance covers accidents but excludes negligence-based damages.',
                ),
                _termItem(
                  '6. Overdue',
                  'Late returns will incur a penalty fee as specified in the service agreement.',
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Close',
              style: TextStyle(color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _termItem(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            content,
            style: const TextStyle(fontSize: 13, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Future<void> _selectDate(BuildContext context, bool isStart) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: AppTheme.darkTheme.copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: AppColors.secondary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          if (_endDate != null && _endDate!.isBefore(_startDate!)) {
            _endDate = null;
          }
        } else {
          _endDate = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.background,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Container(
        width: 500,
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _currentStep == 1
                      ? 'Rent Car'
                      : (_currentStep == 2
                            ? 'Confirm Rental'
                            : (_currentStep == 3
                                  ? 'Payment'
                                  : 'Transaction Receipt')),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_currentStep < 4)
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
              ],
            ),
            const Divider(height: 32),
            if (_currentStep == 1) _buildStep1(),
            if (_currentStep == 2) _buildStep2(),
            if (_currentStep == 3) _buildStep3(),
            if (_currentStep == 4) _buildStep4(),
          ],
        ),
      ),
    );
  }

  Widget _buildStep1() {
    return Column(
      children: [
        _buildTextField(
          'Client Name',
          _clientNameController,
          Icons.person_outline,
        ),
        const SizedBox(height: 16),
        _buildTextField(
          'Contact Number',
          _clientContactController,
          Icons.phone_android_outlined,
          isNum: true,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildDateTile(
                'Start Date',
                _startDate,
                () => _selectDate(context, true),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildDateTile(
                'End Date',
                _endDate,
                () => _selectDate(context, false),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.secondary.withOpacity(0.5),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              _buildSummaryRow(
                'Daily Rate',
                '₱${widget.car.rentRate.toStringAsFixed(2)}',
              ),
              const SizedBox(height: 8),
              _buildSummaryRow('Total Days', '$_totalDays days'),
              const Divider(height: 24),
              _buildSummaryRow(
                'Total Price',
                '₱${_totalPrice.toStringAsFixed(2)}',
                isBold: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed:
                (_clientNameController.text.isNotEmpty &&
                    _clientContactController.text.isNotEmpty &&
                    _totalDays > 0)
                ? _nextStep
                : null,
            child: const Text('Proceed to Confirmation'),
          ),
        ),
      ],
    );
  }

  Widget _buildStep2() {
    return Column(
      children: [
        _buildSummaryBox([
          _buildSummaryRow('Car Name', widget.car.name),
          _buildSummaryRow('Client Name', _clientNameController.text),
          _buildSummaryRow(
            'Start Date',
            _startDate.toString().substring(0, 10),
          ),
          _buildSummaryRow('End Date', _endDate.toString().substring(0, 10)),
          _buildSummaryRow('Number of Days', '$_totalDays'),
          _buildSummaryRow(
            'Daily Rate',
            '₱${widget.car.rentRate.toStringAsFixed(2)}',
          ),
          const Divider(height: 24),
          _buildSummaryRow(
            'Total Amount',
            '₱${_totalPrice.toStringAsFixed(2)}',
            isBold: true,
          ),
        ]),
        const SizedBox(height: 24),
        Row(
          children: [
            Checkbox(
              value: _agreedToTerms,
              onChanged: (v) => setState(() => _agreedToTerms = v!),
              activeColor: AppColors.primary,
            ),
            Expanded(
              child: GestureDetector(
                onTap: _showTermsDialog,
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white,
                        fontFamily: 'Outfit',
                      ),
                      children: [
                        const TextSpan(text: 'I agree to the '),
                        TextSpan(
                          text: 'Terms and Conditions',
                          style: TextStyle(
                            color: AppColors.primary,
                            decoration: TextDecoration.underline,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 32),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _prevStep,
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton(
                onPressed: _agreedToTerms ? _nextStep : null,
                child: const Text('Confirm Rental'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStep3() {
    return Column(
      children: [
        _buildSummaryRow(
          'Total Amount',
          '₱${_totalPrice.toStringAsFixed(2)}',
          isBold: true,
        ),
        const SizedBox(height: 24),
        _buildDropdown(
          'Payment Method',
          ['Cash', 'GCash', 'Bank Transfer'],
          _paymentMethod,
          (v) => setState(() => _paymentMethod = v!),
        ),
        const SizedBox(height: 16),
        _buildTextField(
          'Amount Received',
          _amountReceivedController,
          Icons.payments_outlined,
          isNum: true,
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _change >= 0
                ? Colors.green.withOpacity(0.1)
                : Colors.red.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _change >= 0
                  ? Colors.green.withOpacity(0.3)
                  : Colors.red.withOpacity(0.3),
            ),
          ),
          child: _buildSummaryRow(
            'Change',
            '₱${_change.toStringAsFixed(2)}',
            isBold: true,
          ),
        ),
        const SizedBox(height: 32),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton(
                onPressed:
                    (_change >= 0 && _amountReceivedController.text.isNotEmpty)
                    ? _confirmFinal
                    : null,
                child: const Text('Confirm Payment'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStep4() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.green.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Column(
            children: [
              Icon(Icons.check_circle_rounded, color: Colors.green, size: 48),
              SizedBox(height: 8),
              Text(
                'Payment Received Successfully',
                style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _buildSummaryBox([
          const Center(
            child: Text(
              'OFFICIAL RECEIPT',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ),
          const Divider(height: 32),
          _buildSummaryRow(
            'Reference ID',
            'REC-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
          ),
          _buildSummaryRow('Date', DateTime.now().toString().substring(0, 16)),
          const Divider(height: 24),
          _buildSummaryRow('Client', _clientNameController.text),
          _buildSummaryRow('Vehicle', widget.car.name),
          _buildSummaryRow('Duration', '$_totalDays Days'),
          const Divider(height: 24),
          _buildSummaryRow('Payment Method', _paymentMethod),
          _buildSummaryRow(
            'Total Amount',
            '₱${_totalPrice.toStringAsFixed(2)}',
          ),
          _buildSummaryRow(
            'Amount Received',
            '₱${(double.tryParse(_amountReceivedController.text) ?? _totalPrice).toStringAsFixed(2)}',
          ),
          _buildSummaryRow(
            'Change',
            '₱${_change.toStringAsFixed(2)}',
            isBold: true,
          ),
        ]),
        const SizedBox(height: 32),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Close & Back to Fleet'),
          ),
        ),
      ],
    );
  }

  void _confirmFinal() {
    // 1. Prepare Rental Data
    final rental = RentalModel(
      rentalId: DateTime.now().millisecondsSinceEpoch.toString(),
      carId: widget.car.id,
      carName: widget.car.name,
      clientName: _clientNameController.text,
      contactNumber: _clientContactController.text,
      startDate: _startDate!,
      endDate: _endDate!,
      totalDays: _totalDays,
      dailyRate: widget.car.rentRate,
      totalPrice: _totalPrice,
      paymentMethod: _paymentMethod,
      amountPaid:
          double.tryParse(_amountReceivedController.text) ?? _totalPrice,
      createdAt: DateTime.now(),
    );

    // 2. Perform Local Updates Instantly
    final provider = Provider.of<RentalProvider>(context, listen: false);
    provider.addRental(rental);

    // 3. Go to Receipt Step instead of Closing
    setState(() {
      _currentStep = 4;
    });

    // 4. Background Firestore Sync
    if (isFirebaseConnected) {
      FirebaseFirestore.instance
          .collection('rentals')
          .doc(rental.rentalId)
          .set(rental.toMap())
          .catchError((e) => debugPrint('Rental save error: $e'));

      FirebaseFirestore.instance
          .collection('cars')
          .doc(widget.car.id)
          .update({'availabilityStatus': 'Rented'})
          .catchError((e) => debugPrint('Car status update error: $e'));
    }
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller,
    IconData icon, {
    bool isNum = false,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: isNum ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppColors.primary, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
      onChanged: (v) => setState(() {}),
    );
  }

  Widget _buildDateTile(String label, DateTime? date, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white.withOpacity(0.1)),
          borderRadius: BorderRadius.circular(16),
          color: AppColors.cardBg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 4),
            Text(
              date == null ? 'Select Date' : date.toString().substring(0, 10),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(color: isBold ? Colors.white : Colors.grey),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            fontSize: isBold ? 18 : 14,
            color: isBold ? AppColors.accent : Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryBox(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        children: children
            .map(
              (e) =>
                  Padding(padding: const EdgeInsets.only(bottom: 8), child: e),
            )
            .toList(),
      ),
    );
  }

  Widget _buildDropdown(
    String label,
    List<String> items,
    String value,
    Function(String?) onChange,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              dropdownColor: AppColors.cardBg,
              items: items
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: onChange,
            ),
          ),
        ),
      ],
    );
  }
}
