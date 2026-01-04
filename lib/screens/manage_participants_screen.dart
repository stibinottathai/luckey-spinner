import 'package:flutter/material.dart';
import '../models/participant.dart';
import '../database/database_helper.dart';

class ManageParticipantsScreen extends StatefulWidget {
  const ManageParticipantsScreen({super.key});

  @override
  State<ManageParticipantsScreen> createState() =>
      _ManageParticipantsScreenState();
}

class _ManageParticipantsScreenState extends State<ManageParticipantsScreen>
    with TickerProviderStateMixin {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  List<Participant> _participants = [];
  List<Participant> _filteredParticipants = [];
  bool _isLoading = true;
  Participant? _editingParticipant;
  String _searchQuery = '';

  // Animation controllers
  late AnimationController _headerController;
  late Animation<double> _headerSlideAnimation;
  late Animation<double> _headerFadeAnimation;
  late AnimationController _formController;
  late Animation<double> _formScaleAnimation;
  late Animation<double> _formFadeAnimation;
  late AnimationController _listController;

  @override
  void initState() {
    super.initState();

    // Header animation
    _headerController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _headerSlideAnimation = Tween<double>(begin: -30, end: 0).animate(
      CurvedAnimation(parent: _headerController, curve: Curves.easeOutCubic),
    );
    _headerFadeAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _headerController, curve: Curves.easeIn));

    // Form animation
    _formController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _formScaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _formController, curve: Curves.easeOutCubic),
    );
    _formFadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _formController, curve: Curves.easeIn));

    // List animation
    _listController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    // Start animations
    _headerController.forward();
    Future.delayed(const Duration(milliseconds: 200), () {
      _formController.forward();
    });

    _loadParticipants();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _searchController.dispose();
    _headerController.dispose();
    _formController.dispose();
    _listController.dispose();
    super.dispose();
  }

  Future<void> _loadParticipants() async {
    setState(() => _isLoading = true);
    final participants = await _dbHelper.getAllParticipants();
    setState(() {
      _participants = participants;
      _filterParticipants();
      _isLoading = false;
    });
    // Trigger list animation
    _listController.reset();
    _listController.forward();
  }

  void _filterParticipants() {
    if (_searchQuery.isEmpty) {
      _filteredParticipants = List.from(_participants);
    } else {
      _filteredParticipants = _participants
          .where(
            (p) => p.name.toLowerCase().contains(_searchQuery.toLowerCase()),
          )
          .toList();
    }
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
      _filterParticipants();
    });
  }

  Future<void> _addOrUpdateParticipant() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showThemedPopup(
        title: 'Oops!',
        message: 'Please enter a name',
        icon: Icons.warning_amber_rounded,
        iconColor: Colors.white,
        isSuccess: false,
      );
      return;
    }

    // Check for duplicate names (case-insensitive)
    final isDuplicate = _participants.any(
      (p) =>
          p.name.toLowerCase() == name.toLowerCase() &&
          (_editingParticipant == null || p.id != _editingParticipant!.id),
    );

    if (isDuplicate) {
      _showThemedPopup(
        title: 'Duplicate Name',
        message: '"$name" already exists. Please enter a different name.',
        icon: Icons.person_off_rounded,
        iconColor: Colors.white,
        isSuccess: false,
      );
      return;
    }

    if (_editingParticipant != null) {
      // Update existing participant
      final updated = _editingParticipant!.copyWith(name: name);
      await _dbHelper.updateParticipant(updated);
      _showThemedPopup(
        title: 'Updated!',
        message: 'Participant updated successfully',
        icon: Icons.check_circle_rounded,
        iconColor: Colors.white,
        isSuccess: true,
      );
      setState(() => _editingParticipant = null);
    } else {
      // Add new participant
      await _dbHelper.insertParticipant(Participant(name: name));
      _showThemedPopup(
        title: 'Added!',
        message: 'Participant added successfully',
        icon: Icons.person_add_alt_1_rounded,
        iconColor: Colors.white,
        isSuccess: true,
      );
    }

    _nameController.clear();
    _loadParticipants();
  }

  Future<void> _deleteParticipant(Participant participant) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Participant'),
        content: Text('Are you sure you want to delete ${participant.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && participant.id != null) {
      await _dbHelper.deleteParticipant(participant.id!);
      _showThemedPopup(
        title: 'Deleted!',
        message: 'Participant deleted successfully',
        icon: Icons.delete_sweep_rounded,
        iconColor: Colors.white,
        isSuccess: true,
      );
      _loadParticipants();
    }
  }

  void _startEditing(Participant participant) {
    setState(() {
      _editingParticipant = participant;
      _nameController.text = participant.name;
    });
  }

  void _cancelEditing() {
    setState(() {
      _editingParticipant = null;
      _nameController.clear();
    });
  }

  // Beautiful themed popup dialog
  void _showThemedPopup({
    required String title,
    required String message,
    required IconData icon,
    required Color iconColor,
    bool isSuccess = true,
  }) {
    bool isDialogOpen = true;

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) {
        return Container();
      },
      transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
        );
        return ScaleTransition(
          scale: curvedAnimation,
          child: FadeTransition(
            opacity: animation,
            child: AlertDialog(
              backgroundColor: Colors.transparent,
              contentPadding: EdgeInsets.zero,
              content: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isSuccess
                        ? [const Color(0xFF667EEA), const Color(0xFF764BA2)]
                        : [const Color(0xFFFF6B6B), const Color(0xFFEE5A5A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color:
                          (isSuccess
                                  ? const Color(0xFF667EEA)
                                  : const Color(0xFFFF6B6B))
                              .withOpacity(0.4),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Animated Icon
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.elasticOut,
                      builder: (context, value, child) {
                        return Transform.scale(
                          scale: value,
                          child: Container(
                            width: 70,
                            height: 70,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(icon, color: iconColor, size: 40),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    // Title
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    // Message
                    Text(
                      message,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.9),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    // OK Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          isDialogOpen = false;
                          Navigator.pop(dialogContext);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: isSuccess
                              ? const Color(0xFF667EEA)
                              : const Color(0xFFFF6B6B),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: const Text(
                          'OK',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ).then((_) {
      isDialogOpen = false;
    });

    // Auto dismiss after 2 seconds
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted && isDialogOpen) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    });
  }

  Future<void> _deleteAllParticipants() async {
    if (_participants.isEmpty) {
      _showThemedPopup(
        title: 'No Participants',
        message: 'There are no participants to delete',
        icon: Icons.info_outline_rounded,
        iconColor: Colors.white,
        isSuccess: false,
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete All Participants'),
        content: Text(
          'Are you sure you want to delete all ${_participants.length} participants? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete All'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _dbHelper.deleteAllParticipants();
      _showThemedPopup(
        title: 'All Deleted!',
        message: 'All participants deleted successfully',
        icon: Icons.delete_forever_rounded,
        iconColor: Colors.white,
        isSuccess: true,
      );
      _loadParticipants();
      _cancelEditing();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = Colors.white;
    final subtextColor = Colors.white70;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [const Color(0xFF1A1A2E), const Color(0xFF16213E)]
                : [const Color(0xFF667EEA), const Color(0xFF764BA2)],
          ),
        ),
        child: Column(
          children: [
            // Header with animation
            SafeArea(
              bottom: false,
              child: AnimatedBuilder(
                animation: _headerController,
                builder: (context, child) {
                  return Transform.translate(
                    offset: Offset(0, _headerSlideAnimation.value),
                    child: Opacity(
                      opacity: _headerFadeAnimation.value,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 48,
                              height: 48,
                              child: IconButton(
                                icon: const Icon(Icons.arrow_back_ios_new),
                                color: textColor,
                                onPressed: () => Navigator.pop(context, true),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                'Manage Participants',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: textColor,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 48,
                              height: 48,
                              child: IconButton(
                                icon: const Icon(Icons.delete_sweep),
                                color: _participants.isEmpty
                                    ? textColor.withOpacity(0.3)
                                    : const Color(0xFFFF6B9D),
                                onPressed: _participants.isEmpty
                                    ? null
                                    : _deleteAllParticipants,
                                tooltip: 'Delete All',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Input Section with animation
            AnimatedBuilder(
              animation: _formController,
              builder: (context, child) {
                return Transform.scale(
                  scale: _formScaleAnimation.value.clamp(0.0, 1.0),
                  child: Opacity(
                    opacity: _formFadeAnimation.value.clamp(0.0, 1.0),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Participant Name',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: textColor,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _nameController,
                            maxLength: 20,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              hintText: 'Enter a name',
                              hintStyle: TextStyle(color: subtextColor),
                              counterStyle: TextStyle(color: subtextColor),
                              filled: true,
                              fillColor: Colors.white.withOpacity(0.15),
                              suffixIcon:
                                  ValueListenableBuilder<TextEditingValue>(
                                    valueListenable: _nameController,
                                    builder: (context, value, child) {
                                      return value.text.isNotEmpty
                                          ? IconButton(
                                              icon: const Icon(
                                                Icons.close_rounded,
                                                color: Colors.white70,
                                              ),
                                              onPressed: () {
                                                _nameController.clear();
                                              },
                                              splashRadius: 20,
                                            )
                                          : const SizedBox.shrink();
                                    },
                                  ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: Colors.white.withOpacity(0.3),
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: Colors.white.withOpacity(0.3),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color(0xFFFFC837),
                                  width: 2,
                                ),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 16,
                              ),
                            ),
                            onSubmitted: (_) => _addOrUpdateParticipant(),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  height: 48,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFFFF6B9D),
                                        Color(0xFFFFC837),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: ElevatedButton(
                                    onPressed: _addOrUpdateParticipant,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.transparent,
                                      foregroundColor: Colors.white,
                                      shadowColor: Colors.transparent,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: Text(
                                      _editingParticipant != null
                                          ? 'Update Participant'
                                          : 'Add Participant',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (_editingParticipant != null) ...[
                                const SizedBox(width: 8),
                                SizedBox(
                                  height: 48,
                                  child: OutlinedButton(
                                    onPressed: _cancelEditing,
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: textColor,
                                      side: BorderSide(color: subtextColor),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: const Text('Cancel'),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),

            // Participants List Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'PARTICIPANTS',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: subtextColor,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),

            // Search Field - only show if there are participants
            if (_participants.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(color: Colors.white),
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: 'Search participants...',
                    hintStyle: TextStyle(color: subtextColor),
                    prefixIcon: Icon(Icons.search, color: subtextColor),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear, color: subtextColor),
                            onPressed: () {
                              _searchController.clear();
                              _onSearchChanged('');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.1),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                ),
              ),

            // Participants List
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _participants.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(40.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withOpacity(0.15),
                              ),
                              child: const Icon(
                                Icons.group_add,
                                size: 32,
                                color: Colors.white70,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No participants yet',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: textColor,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Add a name using the field above to get started with your lucky spin!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                color: subtextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : _filteredParticipants.isEmpty && _searchQuery.isNotEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(40.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withOpacity(0.15),
                              ),
                              child: const Icon(
                                Icons.search_off,
                                size: 32,
                                color: Colors.white70,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No results found',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: textColor,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'No participants match "$_searchQuery"',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                color: subtextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _filteredParticipants.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 1),
                      itemBuilder: (context, index) {
                        final participant = _filteredParticipants[index];
                        final isEditing =
                            _editingParticipant?.id == participant.id;

                        return Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            border: Border.all(
                              color: isEditing
                                  ? const Color(0xFFFFC837)
                                  : Colors.white.withOpacity(0.2),
                              width: isEditing ? 2 : 1,
                            ),
                            borderRadius: index == 0
                                ? const BorderRadius.vertical(
                                    top: Radius.circular(12),
                                  )
                                : index == _filteredParticipants.length - 1
                                ? const BorderRadius.vertical(
                                    bottom: Radius.circular(12),
                                  )
                                : BorderRadius.zero,
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withOpacity(0.2),
                              ),
                              child: const Icon(
                                Icons.person,
                                color: Colors.white,
                              ),
                            ),
                            title: Text(
                              participant.name,
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white,
                                fontWeight: isEditing
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit, size: 20),
                                  color: const Color(0xFFFFC837),
                                  onPressed: () => _startEditing(participant),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete, size: 20),
                                  color: const Color(0xFFFF6B9D),
                                  onPressed: () =>
                                      _deleteParticipant(participant),
                                ),
                              ],
                            ),
                          ),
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
