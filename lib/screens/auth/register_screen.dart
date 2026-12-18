import 'package:material_ui/material_ui.dart';
import '../../widgets/stocklink_icon_tile.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';

import '../../theme/app_theme.dart';
import '../../models/models.dart';
import '../../providers/session_provider.dart';
import '../shared/location_picker_screen.dart';

class RegisterScreen extends StatefulWidget {
  final VoidCallback? onRegisterSubmitted;
  final VoidCallback? onNavigateToLogin;

  const RegisterScreen({
    super.key,
    this.onRegisterSubmitted,
    this.onNavigateToLogin,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  UserRole _selectedRole = UserRole.company;
  int _wizardStep = 1;
  final _scroll = ScrollController();

  void _showStep(int step) {
    setState(() => _wizardStep = step);
    FocusScope.of(context).unfocus();
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  bool _isSubmitting = false;

  final ImagePicker _picker = ImagePicker();

  // --- DOCUMENT FILES (XFile) ---
  XFile? _companyLogoFile;
  String? _companyLogoName;

  XFile? _secpDocFileObj;
  String? _secpDocName;

  XFile? _bankIbanFileObj;
  String? _bankIbanName;

  XFile? _form29FileObj;
  String? _form29Name;

  XFile? _pswWebocFileObj;
  String? _pswWebocName;

  XFile? _wholesalerStorePhotoObj;
  String? _wholesalerStorePhotoName;

  XFile? _fbrCertFileObj;
  String? _fbrCertName;

  XFile? _shopkeeperPhotoObj;
  String? _shopkeeperPhotoName;

  XFile? _transporterPhotoObj;
  String? _transporterPhotoName;

  XFile? _vehiclePhotoObj;

  XFile? _vehicleRegFileObj;
  String? _vehicleRegName;

  XFile? _drivingLicenseFileObj;
  String? _drivingLicenseName;

  // --- 1. COMPANY CONTROLLERS ---
  final _companyNameController = TextEditingController();
  final _companyEmailController = TextEditingController();
  final _companyAltEmailController = TextEditingController();
  final _companyPhoneController = TextEditingController();
  final _companyPasswordController = TextEditingController();
  final _companyHeadOfficeController = TextEditingController();
  String? _companyType = 'Private Limited';
  String _companyBusiness = 'Manufacturer';
  final _companyServicesController = TextEditingController();
  final _companyNtnController = TextEditingController();
  final _chamberMembershipController = TextEditingController();

  // --- 2. WHOLESALER CONTROLLERS ---
  final _wholesalerOwnerNameController = TextEditingController();
  final _wholesalerEmailController = TextEditingController();
  final _wholesalerAltEmailController = TextEditingController();
  final _wholesalerPhoneController = TextEditingController();
  final _wholesalerPasswordController = TextEditingController();
  final _wholesalerConfirmPasswordController = TextEditingController();
  final _wholesalerCnicController = TextEditingController();
  final _wholesalerLocationController = TextEditingController();
  final _wholesalerWarehouseNameController = TextEditingController();

  // --- 3. SHOPKEEPER CONTROLLERS ---
  final _shopkeeperOwnerNameController = TextEditingController();
  final _shopkeeperEmailController = TextEditingController();
  final _shopkeeperPhoneController = TextEditingController();
  final _shopkeeperAddressController = TextEditingController();
  final _shopkeeperCnicController = TextEditingController();
  final _shopkeeperPasswordController = TextEditingController();
  final _shopkeeperConfirmPasswordController = TextEditingController();

  // --- 4. TRANSPORTER CONTROLLERS ---
  final _transporterNameController = TextEditingController();
  final _transporterEmailController = TextEditingController();
  final _transporterPhoneController = TextEditingController();
  final _transporterDepotController = TextEditingController();

  final _transporterPasswordController = TextEditingController();
  final _transporterConfirmPasswordController = TextEditingController();
  final _transporterCnicController = TextEditingController();

  @override
  void dispose() {
    _scroll.dispose();
    _companyNameController.dispose();
    _companyEmailController.dispose();
    _companyAltEmailController.dispose();
    _companyPhoneController.dispose();
    _companyPasswordController.dispose();
    _companyHeadOfficeController.dispose();
    _companyServicesController.dispose();
    _companyNtnController.dispose();
    _chamberMembershipController.dispose();

    _wholesalerOwnerNameController.dispose();
    _wholesalerEmailController.dispose();
    _wholesalerAltEmailController.dispose();
    _wholesalerPhoneController.dispose();
    _wholesalerPasswordController.dispose();
    _wholesalerConfirmPasswordController.dispose();
    _wholesalerCnicController.dispose();
    _wholesalerLocationController.dispose();
    _wholesalerWarehouseNameController.dispose();

    _shopkeeperOwnerNameController.dispose();
    _shopkeeperEmailController.dispose();
    _shopkeeperPhoneController.dispose();
    _shopkeeperAddressController.dispose();
    _shopkeeperCnicController.dispose();
    _shopkeeperPasswordController.dispose();
    _shopkeeperConfirmPasswordController.dispose();

    _transporterNameController.dispose();
    _transporterEmailController.dispose();
    _transporterPhoneController.dispose();
    _transporterDepotController.dispose();

    _transporterPasswordController.dispose();
    _transporterConfirmPasswordController.dispose();
    _transporterCnicController.dispose();
    super.dispose();
  }

  final _pins = <TextEditingController, LocationResult>{};

  LocationResult _registrationLocation(TextEditingController field) {
    final pin = _pins[field];
    final address = field.text.trim();
    if (pin != null && pin.address.trim() == address) return pin;
    return LocationResult(address: address, latitude: 0, longitude: 0);
  }

  Future<void> _pickMapLocation(TextEditingController controller) async {
    final result = await Navigator.push<LocationResult>(
      context,
      MaterialPageRoute(
        builder: (_) => LocationPickerScreen(
          initialAddress: controller.text,
        ),
      ),
    );

    if (result != null && mounted) {
      setState(() {
        controller.text = result.address;
        _pins[controller] = result;
      });
    }
  }

  Future<void> _pickFile(Function(XFile, String) onSelected) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (file != null) {
        setState(() {
          onSelected(file, file.name);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error picking document: $e'),
              backgroundColor: AppTheme.error),
        );
      }
    }
  }

  Future<void> _submitRegistration() async {
    setState(() => _isSubmitting = true);
    try {
      final session = context.read<SessionProvider>();

      if (_selectedRole == UserRole.company) {
        if (_companyEmailController.text.trim().isEmpty ||
            _companyPasswordController.text.trim().length < 6) {
          throw Exception(
              'Please provide a valid email and password (min 6 characters).');
        }
        await session.register(
          email: _companyEmailController.text.trim(),
          password: _companyPasswordController.text.trim(),
          displayName: _companyNameController.text.trim(),
          role: 'company',
          businessName: _companyNameController.text.trim(),
          phone: _companyPhoneController.text.trim(),
          location: _registrationLocation(_companyHeadOfficeController),
          companyLogoImage: _companyLogoFile,
          secpDocImage: _secpDocFileObj,
          bankIbanImage: _bankIbanFileObj,
          form29Image: _form29FileObj,
          pswWebocImage: _pswWebocFileObj,
        );
      } else if (_selectedRole == UserRole.wholesaler) {
        if (_wholesalerEmailController.text.trim().isEmpty ||
            _wholesalerPasswordController.text.trim().length < 6) {
          throw Exception(
              'Please provide a valid email and password (min 6 characters).');
        }
        await session.register(
          email: _wholesalerEmailController.text.trim(),
          password: _wholesalerPasswordController.text.trim(),
          displayName: _wholesalerOwnerNameController.text.trim(),
          role: 'wholesaler',
          businessName: _wholesalerWarehouseNameController.text.trim(),
          phone: _wholesalerPhoneController.text.trim(),
          location: _registrationLocation(_wholesalerLocationController),
          shopImage: _wholesalerStorePhotoObj,
          fbrCertImage: _fbrCertFileObj,
        );
      } else if (_selectedRole == UserRole.shopkeeper) {
        if (_shopkeeperEmailController.text.trim().isEmpty ||
            _shopkeeperPasswordController.text.trim().length < 6) {
          throw Exception(
              'Please provide a valid email and password (min 6 characters).');
        }
        await session.register(
          email: _shopkeeperEmailController.text.trim(),
          password: _shopkeeperPasswordController.text.trim(),
          displayName: _shopkeeperOwnerNameController.text.trim(),
          role: 'shopkeeper',
          businessName: 'Retail Store',
          phone: _shopkeeperPhoneController.text.trim(),
          location: _registrationLocation(_shopkeeperAddressController),
          shopImage: _shopkeeperPhotoObj,
        );
      } else if (_selectedRole == UserRole.transporter) {
        if (_transporterEmailController.text.trim().isEmpty ||
            _transporterPasswordController.text.trim().length < 6) {
          throw Exception(
              'Please provide a valid email and password (min 6 characters).');
        }
        await session.register(
          email: _transporterEmailController.text.trim(),
          password: _transporterPasswordController.text.trim(),
          displayName: _transporterNameController.text.trim(),
          role: 'transporter',
          businessName: 'Logistics Fleet',
          phone: _transporterPhoneController.text.trim(),
          location: _registrationLocation(_transporterDepotController),
          vehicleNumber: 'ABC-1234',
          vehicleModel: 'Isuzu 3-Ton Truck',
          shopImage: _transporterPhotoObj,
          vehicleImage: _vehiclePhotoObj,
          vehicleRegImage: _vehicleRegFileObj,
          drivingLicenseImage: _drivingLicenseFileObj,
        );
      }

      if (widget.onRegisterSubmitted != null) {
        widget.onRegisterSubmitted!();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Registration failed: ${e.toString().replaceAll("Exception: ", "")}'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _buildFieldLabel(String label, {bool isMandatory = true}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AppTheme.navy,
          ),
          children: [
            if (isMandatory)
              const TextSpan(
                text: ' *',
                style: TextStyle(
                  color: AppTheme.error,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              )
            else
              const TextSpan(
                text: ' (Optional)',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontWeight: FontWeight.normal,
                  fontSize: 11.5,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFileUploadButton({
    required String label,
    required String? currentFileName,
    required VoidCallback onPick,
    bool isMandatory = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel(label, isMandatory: isMandatory),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color:
                    currentFileName != null ? AppTheme.blue : AppTheme.border),
          ),
          child: Row(
            children: [
              Icon(
                currentFileName != null
                    ? Icons.verified_rounded
                    : Icons.upload_file_rounded,
                color: currentFileName != null
                    ? AppTheme.blue
                    : AppTheme.textMuted,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  currentFileName ?? 'Select document or image from device',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: currentFileName != null
                        ? FontWeight.w700
                        : FontWeight.normal,
                    color: currentFileName != null
                        ? AppTheme.navy
                        : AppTheme.textMuted,
                  ),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(80, 34),
                  backgroundColor: currentFileName != null
                      ? AppTheme.success
                      : AppTheme.blue,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                onPressed: onPick,
                child: Text(
                  currentFileName != null ? 'Uploaded' : 'Browse',
                  style: const TextStyle(
                      fontSize: 11.5, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --- 1. COMPANY WIZARD (3 STEPS) ---
  Widget _buildCompanyStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Column(
            children: [
              GestureDetector(
                onTap: () => _pickFile((file, name) {
                  setState(() {
                    _companyLogoFile = file;
                    _companyLogoName = name;
                  });
                }),
                child: CircleAvatar(
                  radius: 36,
                  backgroundColor: AppTheme.surfaceElevated,
                  child: _companyLogoFile != null
                      ? const ClipOval(
                          child: Icon(Icons.check_circle_rounded,
                              color: AppTheme.success, size: 36),
                        )
                      : const Icon(Icons.add_a_photo_outlined,
                          size: 32, color: AppTheme.blue),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _companyLogoName != null
                    ? 'Logo Selected ✓'
                    : 'Add Company Logo *',
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.blue),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildFieldLabel('Company Name'),
        TextField(
            controller: _companyNameController,
            decoration:
                AppTheme.inputDecoration(hintText: 'Registered business name')),
        const SizedBox(height: 12),
        _buildFieldLabel('Company Email'),
        TextField(
            controller: _companyEmailController,
            decoration:
                AppTheme.inputDecoration(hintText: 'name@business.com')),
        const SizedBox(height: 12),
        _buildFieldLabel('Secondary / Alternate Email', isMandatory: false),
        TextField(
            controller: _companyAltEmailController,
            decoration:
                AppTheme.inputDecoration(hintText: 'name@business.com')),
        const SizedBox(height: 12),
        _buildFieldLabel('Company Contact Number'),
        TextField(
            controller: _companyPhoneController,
            keyboardType: TextInputType.phone,
            decoration: AppTheme.inputDecoration(hintText: '+92 XXX XXXXXXX')),
        const SizedBox(height: 12),
        _buildFieldLabel('Company Password (min 6 chars)'),
        TextField(
            controller: _companyPasswordController,
            obscureText: true,
            decoration: AppTheme.inputDecoration(hintText: '••••••••')),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: () => _showStep(2),
          child: const Text('Continue'),
        ),
      ],
    );
  }

  Widget _buildCompanyStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => _showStep(1)),
            const Expanded(
              child: Text('Company Details (Step 2 of 3)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.navy)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildFieldLabel('Company Head Office Location'),
        TextField(
            controller: _companyHeadOfficeController,
            decoration: AppTheme.inputDecoration(
                hintText: 'Street address and city',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.my_location_rounded,
                      color: AppTheme.blue),
                  tooltip: 'Select on Google Maps',
                  onPressed: () =>
                      _pickMapLocation(_companyHeadOfficeController),
                ))),
        const SizedBox(height: 12),
        _buildFieldLabel('Company Type', isMandatory: false),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.border)),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _companyType,
              isExpanded: true,
              hint: const Text('Select Company Type (Optional)'),
              style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.navy),
              items: const [
                DropdownMenuItem(
                    value: 'Private Limited',
                    child: Text('Private Limited Company')),
                DropdownMenuItem(
                    value: 'Public Limited',
                    child: Text('Public Limited Company')),
                DropdownMenuItem(
                    value: 'Parent Company',
                    child: Text('Parent / Holding Company')),
                DropdownMenuItem(
                    value: 'Partnership Firm', child: Text('Partnership Firm')),
              ],
              onChanged: (val) => setState(() => _companyType = val),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildFieldLabel('Company Business Category'),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.border)),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _companyBusiness,
              isExpanded: true,
              style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.navy),
              items: const [
                DropdownMenuItem(
                    value: 'Manufacturer',
                    child: Text('Manufacturer / Producer')),
                DropdownMenuItem(
                    value: 'Wholesale Distributor',
                    child: Text('Wholesale Distributor')),
                DropdownMenuItem(value: 'Importer', child: Text('Importer')),
                DropdownMenuItem(value: 'Exporter', child: Text('Exporter')),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _companyBusiness = val);
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildFieldLabel('Company Business Services', isMandatory: false),
        TextField(
            controller: _companyServicesController,
            decoration: AppTheme.inputDecoration(
                hintText: 'e.g. OEM Assembly, Warranty Support')),
        const SizedBox(height: 12),
        _buildFieldLabel('National Tax Number (NTN)'),
        TextField(
            controller: _companyNtnController,
            decoration: AppTheme.inputDecoration(hintText: '1234567-8')),
        const SizedBox(height: 12),
        _buildFileUploadButton(
          label: 'SECP Certificate of Incorporation',
          currentFileName: _secpDocName,
          onPick: () => _pickFile((file, name) {
            setState(() {
              _secpDocFileObj = file;
              _secpDocName = name;
            });
          }),
        ),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: () => _showStep(3),
          child: const Text('Continue'),
        ),
      ],
    );
  }

  Widget _buildCompanyStep3() {
    final isImportExport =
        _companyBusiness == 'Importer' || _companyBusiness == 'Exporter';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => _showStep(2)),
            const Expanded(
              child: Text('Compliance & Banking (Step 3 of 3)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.navy)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildFileUploadButton(
          label: 'Official Company Bank Account Title (IBAN Certificate)',
          currentFileName: _bankIbanName,
          onPick: () => _pickFile((file, name) {
            setState(() {
              _bankIbanFileObj = file;
              _bankIbanName = name;
            });
          }),
        ),
        const SizedBox(height: 12),
        _buildFileUploadButton(
          label: 'Form 29 & Form A (for SECP companies)',
          currentFileName: _form29Name,
          onPick: () => _pickFile((file, name) {
            setState(() {
              _form29FileObj = file;
              _form29Name = name;
            });
          }),
        ),
        const SizedBox(height: 12),
        _buildFieldLabel('Chamber of Commerce Membership Number',
            isMandatory: false),
        TextField(
            controller: _chamberMembershipController,
            decoration:
                AppTheme.inputDecoration(hintText: 'e.g. ICCI-REG-99120')),
        const SizedBox(height: 12),
        _buildFileUploadButton(
          label: 'PSW (Pakistan Single Window) / WeBOC ID Certificate',
          currentFileName: _pswWebocName,
          isMandatory: isImportExport,
          onPick: () => _pickFile((file, name) {
            setState(() {
              _pswWebocFileObj = file;
              _pswWebocName = name;
            });
          }),
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _submitRegistration,
          child: _isSubmitting
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2.5))
              : const Text('Submit application'),
        ),
      ],
    );
  }

  // --- 2. WHOLESALER / TRADER WIZARD ---
  Widget _buildWholesalerPage1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Column(
            children: [
              GestureDetector(
                onTap: () => _pickFile((file, name) {
                  setState(() {
                    _wholesalerStorePhotoObj = file;
                    _wholesalerStorePhotoName = name;
                  });
                }),
                child: CircleAvatar(
                  radius: 36,
                  backgroundColor: AppTheme.surfaceElevated,
                  child: _wholesalerStorePhotoObj != null
                      ? const Icon(Icons.check_circle_rounded,
                          color: AppTheme.success, size: 36)
                      : const Icon(Icons.add_a_photo_outlined,
                          size: 32, color: AppTheme.blue),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _wholesalerStorePhotoName != null
                    ? 'Store Photo Selected ✓'
                    : 'Photo of Store or Warehouse *',
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.blue),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildFieldLabel('Owner Name'),
        TextField(
            controller: _wholesalerOwnerNameController,
            decoration: AppTheme.inputDecoration(hintText: 'Full name')),
        const SizedBox(height: 12),
        _buildFieldLabel('Warehouse / Store Name'),
        TextField(
            controller: _wholesalerWarehouseNameController,
            decoration: AppTheme.inputDecoration(hintText: 'Warehouse name')),
        const SizedBox(height: 12),
        _buildFieldLabel('Store / Warehouse Location'),
        TextField(
            controller: _wholesalerLocationController,
            decoration: AppTheme.inputDecoration(
                hintText: 'Street address and city',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.my_location_rounded,
                      color: AppTheme.blue),
                  tooltip: 'Select on Google Maps',
                  onPressed: () =>
                      _pickMapLocation(_wholesalerLocationController),
                ))),
        const SizedBox(height: 12),
        _buildFieldLabel('Email Address'),
        TextField(
            controller: _wholesalerEmailController,
            decoration:
                AppTheme.inputDecoration(hintText: 'name@business.com')),
        const SizedBox(height: 12),
        _buildFieldLabel('Secondary / Alternate Email', isMandatory: false),
        TextField(
            controller: _wholesalerAltEmailController,
            decoration:
                AppTheme.inputDecoration(hintText: 'name@business.com')),
        const SizedBox(height: 12),
        _buildFieldLabel('Contact Number'),
        TextField(
            controller: _wholesalerPhoneController,
            keyboardType: TextInputType.phone,
            decoration: AppTheme.inputDecoration(hintText: '+92 XXX XXXXXXX')),
        const SizedBox(height: 12),
        _buildFieldLabel('Password (min 6 chars)'),
        TextField(
            controller: _wholesalerPasswordController,
            obscureText: true,
            decoration: AppTheme.inputDecoration(hintText: '••••••••')),
        const SizedBox(height: 12),
        _buildFieldLabel('Confirm Password'),
        TextField(
            controller: _wholesalerConfirmPasswordController,
            obscureText: true,
            decoration: AppTheme.inputDecoration(hintText: '••••••••')),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: () {
            if (_wholesalerPasswordController.text !=
                _wholesalerConfirmPasswordController.text) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Passwords do not match!'),
                  backgroundColor: AppTheme.error));
              return;
            }
            _showStep(2);
          },
          child: const Text('Continue'),
        ),
      ],
    );
  }

  Widget _buildWholesalerPage2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => _showStep(1)),
            const Expanded(
              child: Text('Wholesaler Verification (Page 2 of 2)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.navy)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildFieldLabel('Owner CNIC Number'),
        TextField(
            controller: _wholesalerCnicController,
            decoration: AppTheme.inputDecoration(hintText: 'XXXXX-XXXXXXX-X')),
        const SizedBox(height: 12),
        _buildFileUploadButton(
          label: 'FBR Registration Certificate',
          currentFileName: _fbrCertName,
          onPick: () => _pickFile((file, name) {
            setState(() {
              _fbrCertFileObj = file;
              _fbrCertName = name;
            });
          }),
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _submitRegistration,
          child: _isSubmitting
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2.5))
              : const Text('Submit Wholesaler Account Request'),
        ),
      ],
    );
  }

  // --- 3. SHOPKEEPER WIZARD ---
  Widget _buildShopkeeperForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Column(
            children: [
              GestureDetector(
                onTap: () => _pickFile((file, name) {
                  setState(() {
                    _shopkeeperPhotoObj = file;
                    _shopkeeperPhotoName = name;
                  });
                }),
                child: CircleAvatar(
                  radius: 36,
                  backgroundColor: AppTheme.surfaceElevated,
                  child: _shopkeeperPhotoObj != null
                      ? const Icon(Icons.check_circle_rounded,
                          color: AppTheme.success, size: 36)
                      : const Icon(Icons.add_a_photo_outlined,
                          size: 32, color: AppTheme.blue),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _shopkeeperPhotoName != null
                    ? 'Shop Photo Selected ✓'
                    : 'Retail Store / Shop Photo *',
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.blue),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildFieldLabel('Retailer / Owner Name'),
        TextField(
            controller: _shopkeeperOwnerNameController,
            decoration: AppTheme.inputDecoration(hintText: 'Full name')),
        const SizedBox(height: 12),
        _buildFieldLabel('Email Address'),
        TextField(
            controller: _shopkeeperEmailController,
            decoration:
                AppTheme.inputDecoration(hintText: 'name@business.com')),
        const SizedBox(height: 12),
        _buildFieldLabel('Contact Number'),
        TextField(
            controller: _shopkeeperPhoneController,
            keyboardType: TextInputType.phone,
            decoration: AppTheme.inputDecoration(hintText: '+92 XXX XXXXXXX')),
        const SizedBox(height: 12),
        _buildFieldLabel('Shop Location Address'),
        TextField(
            controller: _shopkeeperAddressController,
            decoration: AppTheme.inputDecoration(
                hintText: 'Street address and city',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.my_location_rounded,
                      color: AppTheme.blue),
                  tooltip: 'Select on Google Maps',
                  onPressed: () =>
                      _pickMapLocation(_shopkeeperAddressController),
                ))),
        const SizedBox(height: 12),
        _buildFieldLabel('Owner CNIC Number'),
        TextField(
            controller: _shopkeeperCnicController,
            decoration: AppTheme.inputDecoration(hintText: 'XXXXX-XXXXXXX-X')),
        const SizedBox(height: 12),
        _buildFieldLabel('Password (min 6 chars)'),
        TextField(
            controller: _shopkeeperPasswordController,
            obscureText: true,
            decoration: AppTheme.inputDecoration(hintText: '••••••••')),
        const SizedBox(height: 12),
        _buildFieldLabel('Confirm Password'),
        TextField(
            controller: _shopkeeperConfirmPasswordController,
            obscureText: true,
            decoration: AppTheme.inputDecoration(hintText: '••••••••')),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: () {
            if (_shopkeeperPasswordController.text !=
                _shopkeeperConfirmPasswordController.text) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Passwords do not match!'),
                  backgroundColor: AppTheme.error));
              return;
            }
            _submitRegistration();
          },
          child: _isSubmitting
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2.5))
              : const Text('Submit Retailer Account Request'),
        ),
      ],
    );
  }

  // --- 4. TRANSPORTER WIZARD ---
  Widget _buildTransporterForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Column(
            children: [
              GestureDetector(
                onTap: () => _pickFile((file, name) {
                  setState(() {
                    _transporterPhotoObj = file;
                    _transporterPhotoName = name;
                  });
                }),
                child: CircleAvatar(
                  radius: 36,
                  backgroundColor: AppTheme.surfaceElevated,
                  child: _transporterPhotoObj != null
                      ? const Icon(Icons.check_circle_rounded,
                          color: AppTheme.success, size: 36)
                      : const Icon(Icons.add_a_photo_outlined,
                          size: 32, color: AppTheme.blue),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _transporterPhotoName != null
                    ? 'Driver Photo Selected ✓'
                    : 'Driver Portrait Photo *',
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.blue),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildFieldLabel('Driver Full Name'),
        TextField(
            controller: _transporterNameController,
            decoration: AppTheme.inputDecoration(hintText: 'Full name')),
        const SizedBox(height: 12),
        _buildFieldLabel('Email Address'),
        TextField(
            controller: _transporterEmailController,
            decoration:
                AppTheme.inputDecoration(hintText: 'name@business.com')),
        const SizedBox(height: 12),
        _buildFieldLabel('Contact Number'),
        TextField(
            controller: _transporterPhoneController,
            keyboardType: TextInputType.phone,
            decoration: AppTheme.inputDecoration(hintText: '+92 XXX XXXXXXX')),
        const SizedBox(height: 12),
        _buildFieldLabel('Depot / Station Address'),
        TextField(
            controller: _transporterDepotController,
            decoration: AppTheme.inputDecoration(
                hintText: 'Street address and city',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.my_location_rounded,
                      color: AppTheme.blue),
                  tooltip: 'Select on Google Maps',
                  onPressed: () =>
                      _pickMapLocation(_transporterDepotController),
                ))),
        const SizedBox(height: 12),
        _buildFieldLabel('CNIC Number'),
        TextField(
            controller: _transporterCnicController,
            decoration: AppTheme.inputDecoration(hintText: 'XXXXX-XXXXXXX-X')),
        const SizedBox(height: 12),
        _buildFileUploadButton(
          label: 'Vehicle Registration Book / Papers',
          currentFileName: _vehicleRegName,
          onPick: () => _pickFile((file, name) {
            setState(() {
              _vehicleRegFileObj = file;
              _vehicleRegName = name;
            });
          }),
        ),
        const SizedBox(height: 12),
        _buildFileUploadButton(
          label: 'Commercial Driving License Permit',
          currentFileName: _drivingLicenseName,
          onPick: () => _pickFile((file, name) {
            setState(() {
              _drivingLicenseFileObj = file;
              _drivingLicenseName = name;
            });
          }),
        ),
        const SizedBox(height: 12),
        _buildFieldLabel('Password (min 6 chars)'),
        TextField(
            controller: _transporterPasswordController,
            obscureText: true,
            decoration: AppTheme.inputDecoration(hintText: '••••••••')),
        const SizedBox(height: 12),
        _buildFieldLabel('Confirm Password'),
        TextField(
            controller: _transporterConfirmPasswordController,
            obscureText: true,
            decoration: AppTheme.inputDecoration(hintText: '••••••••')),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: () {
            if (_transporterPasswordController.text !=
                _transporterConfirmPasswordController.text) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Passwords do not match!'),
                  backgroundColor: AppTheme.error));
              return;
            }
            _submitRegistration();
          },
          child: _isSubmitting
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2.5))
              : const Text('Submit application'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const StockLinkScreenTitle('Business registration',
            icon: Icons.person_add_rounded),
        leading: widget.onNavigateToLogin != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: widget.onNavigateToLogin,
              )
            : null,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          controller: _scroll,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding:
              EdgeInsets.all(MediaQuery.sizeOf(context).width < 360 ? 10 : 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Card(
                elevation: 0,
                child: Padding(
                  padding: EdgeInsets.all(
                      MediaQuery.sizeOf(context).width < 360 ? 14 : 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Create your account',
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.navy),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Choose your role to see which documents you need for verification.',
                        style: TextStyle(
                            fontSize: 12.5, color: AppTheme.textMuted),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),

                      // Role Selector
                      DropdownButtonFormField<UserRole>(
                        isExpanded: true,
                        initialValue: _selectedRole,
                        decoration: AppTheme.inputDecoration(
                          hintText: 'Select Account Role',
                          labelText: 'Select Account Role',
                        ),
                        items: UserRole.values
                            .where((r) => r != UserRole.admin)
                            .map((r) => DropdownMenuItem(
                                value: r,
                                child: Row(children: [
                                  StockLinkIconTile(
                                    size: 28,
                                    icon: switch (r) {
                                      UserRole.company => Icons.factory_rounded,
                                      UserRole.wholesaler =>
                                        Icons.warehouse_rounded,
                                      UserRole.shopkeeper =>
                                        Icons.storefront_rounded,
                                      UserRole.transporter =>
                                        Icons.local_shipping_rounded,
                                      UserRole.admin =>
                                        Icons.admin_panel_settings_rounded,
                                    },
                                  ),
                                  const SizedBox(width: 10),
                                  Flexible(
                                      child: Text(r.displayName,
                                          overflow: TextOverflow.ellipsis)),
                                ])))
                            .toList(),
                        onChanged: (role) {
                          if (role != null) {
                            setState(() {
                              _selectedRole = role;
                              _wizardStep = 1;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 24),

                      if (_selectedRole == UserRole.company ||
                          _selectedRole == UserRole.wholesaler) ...[
                        LinearProgressIndicator(
                          value: _wizardStep /
                              (_selectedRole == UserRole.company ? 3 : 2),
                          borderRadius: BorderRadius.circular(8),
                          minHeight: 6,
                          backgroundColor: AppTheme.surfaceElevated,
                          semanticsLabel: 'Registration progress',
                        ),
                        const SizedBox(height: 16),
                      ],
                      // Role-Specific Wizard / Forms
                      if (_selectedRole == UserRole.company) ...[
                        if (_wizardStep == 1) _buildCompanyStep1(),
                        if (_wizardStep == 2) _buildCompanyStep2(),
                        if (_wizardStep == 3) _buildCompanyStep3(),
                      ] else if (_selectedRole == UserRole.wholesaler) ...[
                        if (_wizardStep == 1) _buildWholesalerPage1(),
                        if (_wizardStep == 2) _buildWholesalerPage2(),
                      ] else if (_selectedRole == UserRole.shopkeeper) ...[
                        _buildShopkeeperForm(),
                      ] else if (_selectedRole == UserRole.transporter) ...[
                        _buildTransporterForm(),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
