import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../models/client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_layout.dart';
import '../../providers/rental_provider.dart';
import '../../main.dart';

class ClientManagementScreen extends StatefulWidget {
  const ClientManagementScreen({Key? key}) : super(key: key);

  @override
  State<ClientManagementScreen> createState() => _ClientManagementScreenState();
}

class _ClientManagementScreenState extends State<ClientManagementScreen> {
  @override
  Widget build(BuildContext context) {
    final rentalProvider = Provider.of<RentalProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Client Database'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_client_fab', // Added unique tag
        onPressed: () => _showAddClientDialog(context),
        label: const Text('Register New Client'),
        icon: const Icon(Icons.person_add_rounded),
        backgroundColor: AppColors.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      body: !isFirebaseConnected
          ? _buildGenericList(rentalProvider.clients, rentalProvider)
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('clients').orderBy('name').snapshots(),
              builder: (context, snapshot) {
                // Combine Firebase and Demo Items
                List<ClientModel> firebaseClients = [];
                if (snapshot.hasData) {
                  firebaseClients = snapshot.data!.docs.map((doc) => ClientModel.fromFirestore(doc)).toList();
                }

                // Merge and filter duplicates by ID and Name/Email (fuzzy cleanup)
                final firebaseIds = firebaseClients.map((c) => c.id).toSet();
                final firebaseFuzzyKeys = firebaseClients.map((c) => '${c.name.toLowerCase()}_${c.email.toLowerCase()}').toSet();

                // Deduplicate firebase list itself (to hide existing db mess)
                final Map<String, ClientModel> uniqueFirebase = {};
                for (var c in firebaseClients) {
                  uniqueFirebase['${c.name.toLowerCase()}_${c.email.toLowerCase()}'] = c;
                }

                final demoClients = rentalProvider.clients.where((c) {
                  final key = '${c.name.toLowerCase()}_${c.email.toLowerCase()}';
                  return !firebaseIds.contains(c.id) && !firebaseFuzzyKeys.contains(key);
                }).toList();

                final allClients = [...uniqueFirebase.values, ...demoClients];

                if (allClients.isEmpty) return _buildEmptyState();

                return _buildGenericList(allClients, rentalProvider);
              },
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.people_outline_rounded, size: 80, color: Colors.white.withOpacity(0.1)),
          const SizedBox(height: 16),
          const Text('No clients registered yet.', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildGenericList(List<ClientModel> clients, RentalProvider provider) {
    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: clients.length,
      itemBuilder: (context, index) {
        final client = clients[index];
        // Match by ID instead of instance equality
        final localIndex = provider.clients.indexWhere((c) => c.id == client.id);

        return _ClientCard(
          client: client,
          onUpdate: (updated) {
            if (localIndex != -1) provider.updateClient(localIndex, updated);
          },
          onDelete: () {
            if (localIndex != -1) provider.deleteClient(localIndex);
          },
        );
      },
    );
  }

  void _showAddClientDialog(BuildContext context) {
    showDialog(context: context, barrierDismissible: false, builder: (_) => _ClientFormDialog(
      onSave: (newClient) {
        Provider.of<RentalProvider>(context, listen: false).addClient(newClient);
      },
    ));
  }
}

class _ClientCard extends StatelessWidget {
  final ClientModel client;
  final Function(ClientModel)? onUpdate;
  final VoidCallback? onDelete;

  const _ClientCard({required this.client, this.onUpdate, this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withOpacity(0.1),
          child: client.licensePhotoUrl != null
            ? ClipOval(child: Image.network(client.licensePhotoUrl!, fit: BoxFit.cover, width: 40, height: 40))
            : Text(client.name[0].toUpperCase(), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
        ),
        title: Text(client.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('${client.phone} • ${client.email}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _detailRow('Drivers License', client.driversLicense),
                _detailRow('Address', client.address),
                _detailRow('Nationality', client.nationality),
                _detailRow('Emergency Contact', client.emergencyContact),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(onPressed: () => _showEditDialog(context), icon: const Icon(Icons.edit_rounded, size: 18), label: const Text('Edit')),
                    const SizedBox(width: 8),
                    TextButton.icon(onPressed: () => _deleteClient(context), icon: const Icon(Icons.delete_rounded, size: 18, color: Colors.redAccent), label: const Text('Remove', style: TextStyle(color: Colors.redAccent))),
                  ],
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [Text('$label: ', style: const TextStyle(color: Colors.grey, fontSize: 13)), Text(value, style: const TextStyle(fontSize: 13))]),
    );
  }

  void _showEditDialog(BuildContext context) {
    showDialog(context: context, builder: (_) => _ClientFormDialog(client: client, onSave: onUpdate));
  }

  void _deleteClient(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Client'),
        content: Text('Are you sure you want to remove ${client.name} from the database?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              if (isFirebaseConnected) {
                FirebaseFirestore.instance.collection('clients').doc(client.id).delete();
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

class _ClientFormDialog extends StatefulWidget {
  final ClientModel? client;
  final Function(ClientModel)? onSave;

  const _ClientFormDialog({this.client, this.onSave});

  @override
  State<_ClientFormDialog> createState() => _ClientFormDialogState();
}

class _ClientFormDialogState extends State<_ClientFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;
  late TextEditingController _licenseController;
  late TextEditingController _ageController;
  late TextEditingController _emergencyController;
  late TextEditingController _nationalityController;
  late TextEditingController _validIDController;
  late TextEditingController _workController;

  String _appointmentType = 'Face to Face';
  String _paymentMethod = 'Cash';

  String? _pickedImagePath;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.client?.name ?? '');
    _emailController = TextEditingController(text: widget.client?.email ?? '');
    _phoneController = TextEditingController(text: widget.client?.phone ?? '');
    _addressController = TextEditingController(text: widget.client?.address ?? '');
    _licenseController = TextEditingController(text: widget.client?.driversLicense ?? '');
    _ageController = TextEditingController(text: widget.client?.age.toString() ?? '');
    _emergencyController = TextEditingController(text: widget.client?.emergencyContact ?? '');
    _nationalityController = TextEditingController(text: widget.client?.nationality ?? 'Filipino');
    _validIDController = TextEditingController(text: widget.client?.validID ?? '');
    _workController = TextEditingController(text: widget.client?.work ?? '');
    _appointmentType = widget.client?.appointmentType ?? 'Face to Face';
    _paymentMethod = widget.client?.paymentMethod ?? 'Cash';
    _pickedImagePath = widget.client?.licensePhotoUrl;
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
        width: 500,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.client == null ? 'Register New Client' : 'Edit Client Profile', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                const SizedBox(height: 24),
                Center(
                  child: GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      width: 120, height: 120,
                      decoration: BoxDecoration(
                        color: AppColors.cardBg, shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withOpacity(0.1)),
                        image: _pickedImagePath != null
                            ? DecorationImage(
                                image: NetworkImage(_pickedImagePath!),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: _pickedImagePath == null ? const Icon(Icons.add_a_photo_rounded, color: AppColors.primary, size: 40) : null,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _field('Full Name (e.g. Dela Cruz, Juan)', _nameController, Icons.person_rounded, validate: (v) {
                  if (v == null || !v.contains(' ')) return 'Please enter full name (First & Last)';
                  return null;
                }),
                _field('Email Address', _emailController, Icons.email_rounded, validate: (v) {
                  if (v == null || !v.contains('@') || !v.contains('.')) return 'Invalid email format';
                  return null;
                }),
                Row(
                  children: [
                    Expanded(child: _field('Phone (11-digits)', _phoneController, Icons.phone_android_rounded, isNum: true, validate: (v) {
                      if (v == null || v.length != 11 || !v.startsWith('09')) return 'Must be 11 digits (09...)';
                      return null;
                    })),
                    const SizedBox(width: 16),
                    Expanded(child: _field('Age (18-100)', _ageController, Icons.cake_rounded, isNum: true, validate: (v) {
                      final age = int.tryParse(v ?? '');
                      if (age == null || age < 18 || age > 100) return 'Must be 18-100';
                      return null;
                    })),
                  ],
                ),
                _field('Complete Home Address', _addressController, Icons.home_rounded, validate: (v) {
                  if (v == null || v.length < 10) return 'Please provide more address details';
                  return null;
                }),
                _field('Drivers License (X00-00-000000)', _licenseController, Icons.badge_rounded),
                _field('Emergency Contact (Name & Number)', _emergencyController, Icons.contact_emergency_rounded, isNum: false, validate: (v) {
                  if (v == null || v.length < 5) return 'Please provide name and contact number';
                  return null;
                }),
                Row(
                  children: [
                    Expanded(child: _field('Nationality', _nationalityController, Icons.flag_rounded)),
                    const SizedBox(width: 16),
                    Expanded(child: _field('Valid ID (Type & ID No.)', _validIDController, Icons.badge_rounded)),
                  ],
                ),
                _field('Nature of Work / Occupation', _workController, Icons.work_rounded),
                Row(
                  children: [
                    Expanded(child: _dropdown('Appointment Type', ['Face to Face', 'Online Appointment'], _appointmentType, (v) => setState(() => _appointmentType = v!))),
                    const SizedBox(width: 16),
                    Expanded(child: _dropdown('Payment Method', ['Cash', 'Bank Transfer', 'Credit Card', 'G-Cash'], _paymentMethod, (v) => setState(() => _paymentMethod = v!))),
                  ],
                ),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Discard'))),
                    const SizedBox(width: 16),
                    Expanded(child: ElevatedButton(onPressed: _submit, child: const Text('Save Registration'))),
                  ],
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController ctrl, IconData icon, {bool isNum = false, String? Function(String?)? validate}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: ctrl,
        keyboardType: isNum ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon, size: 20, color: AppColors.primary)),
        validator: validate ?? (v) => v!.isEmpty ? 'Required' : null,
      ),
    );
  }

  Widget _dropdown(String label, List<String> items, String value, Function(String?) onChange) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(color: AppColors.cardBg.withOpacity(0.5), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.1))),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value, isExpanded: true, dropdownColor: AppColors.cardBg,
              items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 14)))).toList(),
              onChanged: onChange
            )
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      final clientData = ClientModel(
        id: widget.client?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        name: _nameController.text,
        email: _emailController.text,
        phone: _phoneController.text,
        address: _addressController.text,
        driversLicense: _licenseController.text,
        age: int.parse(_ageController.text),
        emergencyContact: _emergencyController.text,
        nationality: _nationalityController.text,
        validID: _validIDController.text,
        work: _workController.text,
        appointmentType: _appointmentType,
        paymentMethod: _paymentMethod,
        licensePhotoUrl: _pickedImagePath,
      );

      if (isFirebaseConnected) {
        try {
          final dataMap = clientData.toMap();
          if (widget.client == null) {
            FirebaseFirestore.instance.collection('clients').doc(clientData.id).set(dataMap);
          } else {
            FirebaseFirestore.instance.collection('clients').doc(widget.client!.id).update(dataMap);
          }
        } catch (e) {
          debugPrint('Firestore client write failed: $e');
        }
      }

      if (widget.onSave != null) widget.onSave!(clientData);
      Navigator.pop(context);
    }
  }
}
