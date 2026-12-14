import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'data/setup_repository.dart';
import 'models/bike.dart';
import 'models/setup_backup.dart';
import 'models/setup_entry.dart';

void main() {
  runApp(const EnduroTuneApp());
}

class EnduroTuneApp extends StatefulWidget {
  const EnduroTuneApp({super.key});

  @override
  State<EnduroTuneApp> createState() => _EnduroTuneAppState();
}

class _EnduroTuneAppState extends State<EnduroTuneApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.dark
          ? ThemeMode.light
          : ThemeMode.dark;
    });
  }

  ThemeData _theme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final colors = ColorScheme.fromSeed(
      seedColor: isDark ? const Color(0xFF8ED1AC) : const Color(0xFF174C38),
      brightness: brightness,
    );
    return ThemeData(
      colorScheme: colors,
      scaffoldBackgroundColor: isDark
          ? const Color(0xFF101713)
          : const Color(0xFFF3F5F1),
      appBarTheme: AppBarTheme(
        backgroundColor: isDark
            ? const Color(0xFF101713)
            : const Color(0xFFF3F5F1),
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: isDark ? const Color(0xFF1A241E) : Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: isDark ? const Color(0xFF2A382F) : const Color(0xFFE5EAE4),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark
            ? const Color(0xFF151D18)
            : const Color(0xFFFAFBF8),
        indicatorColor: colors.primaryContainer,
        elevation: 0,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark
            ? const Color(0xFF1A241E)
            : const Color(0xFFFAFBF8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF202B24) : const Color(0xFFF8FAF6),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: isDark ? const Color(0xFF35443A) : const Color(0xFFE3E9E1),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
      ),
      useMaterial3: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EnduroTune',
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      themeMode: _themeMode,
      home: JournalPage(
        isDarkMode: _themeMode == ThemeMode.dark,
        onThemeToggle: _toggleTheme,
      ),
    );
  }
}

class JournalPage extends StatefulWidget {
  const JournalPage({
    super.key,
    this.repository,
    required this.isDarkMode,
    required this.onThemeToggle,
  });

  final SetupRepository? repository;
  final bool isDarkMode;
  final VoidCallback onThemeToggle;

  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage> {
  late final SetupRepository _repository;
  List<Bike> _bikes = [];
  List<SetupEntry> _entries = [];
  bool _isLoading = true;
  bool _isSaving = false;
  String? _loadError;
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? SetupRepository();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final bikes = await _repository.loadBikes();
      final entries = await _repository.loadEntries();
      if (!mounted) return;
      setState(() {
        _bikes = bikes;
        _entries = entries..sort(_compareEntriesDescending);
        _isLoading = false;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _addBike() => _editBike();

  Future<void> _editBike({Bike? existing}) async {
    final bike = await showDialog<Bike>(
      context: context,
      builder: (context) => _EditBikeDialog(bike: existing),
    );
    if (bike == null) return;

    setState(() => _isSaving = true);
    try {
      if (existing == null) {
        await _repository.saveBike(bike);
      } else {
        await _repository.updateBike(bike);
      }
      if (!mounted) return;
      setState(() {
        _bikes = existing == null
            ? [..._bikes, bike]
            : _bikes.map((item) => item.id == bike.id ? bike : item).toList();
        _isSaving = false;
      });
    } on Exception catch (error) {
      _showError(
        existing == null
            ? 'Enregistrement du vélo impossible'
            : 'Modification du vélo impossible',
        error,
      );
    }
  }

  Future<void> _addEntry() async {
    if (_bikes.isEmpty) {
      setState(() => _selectedTab = 1);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Ajoute d’abord un vélo.')));
      return;
    }

    final eligibleBikes = _bikesWithSetupParameters;
    if (eligibleBikes.isEmpty) {
      setState(() => _selectedTab = 1);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Ajoute un composant et ses paramètres dans la fiche vélo.',
          ),
        ),
      );
      return;
    }

    final entry = await showDialog<SetupEntry>(
      context: context,
      builder: (context) => _AddEntryDialog(bikes: eligibleBikes),
    );
    if (entry == null) return;

    setState(() => _isSaving = true);
    try {
      await _repository.saveEntry(entry);
      if (!mounted) return;
      setState(() {
        _entries = [entry, ..._entries]..sort(_compareEntriesDescending);
        _isSaving = false;
        _selectedTab = 0;
      });
    } on Exception catch (error) {
      _showError('Enregistrement du réglage impossible', error);
    }
  }

  List<Bike> get _bikesWithSetupParameters => _bikes
      .where(
        (bike) =>
            bike.components.any((component) => component.parameters.isNotEmpty),
      )
      .toList();

  Future<void> _editEntry(SetupEntry existing) async {
    final entryBike = _bikes.where((bike) => bike.id == existing.bikeId);
    if (entryBike.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Impossible de modifier un réglage dont le vélo a été supprimé.',
          ),
        ),
      );
      return;
    }

    final eligibleBikes = _bikesWithSetupParameters;
    if (!eligibleBikes.any((bike) => bike.id == existing.bikeId)) {
      eligibleBikes.add(entryBike.first);
    }
    final editedEntry = await showDialog<SetupEntry>(
      context: context,
      builder: (context) =>
          _AddEntryDialog(bikes: eligibleBikes, entry: existing),
    );
    if (editedEntry == null) return;

    setState(() => _isSaving = true);
    try {
      await _repository.updateEntry(editedEntry);
      if (!mounted) return;
      setState(() {
        _entries =
            _entries
                .map(
                  (entry) => entry.id == editedEntry.id ? editedEntry : entry,
                )
                .toList()
              ..sort(_compareEntriesDescending);
        _isSaving = false;
        _selectedTab = 0;
      });
    } on Exception catch (error) {
      _showError('Modification du réglage impossible', error);
    }
  }

  Future<void> _exportBackup() async {
    final options = await showDialog<_BackupExportOptions>(
      context: context,
      builder: (context) => const _BackupExportDialog(),
    );
    if (options == null) return;

    setState(() => _isSaving = true);
    try {
      final contents = await _repository.exportBackup(
        includeBikes: options.bikes,
        includeEntries: options.entries,
      );
      final date = DateTime.now().toIso8601String().substring(0, 10);
      final destination = await FilePicker.saveFile(
        dialogTitle: 'Exporter la configuration EnduroTune',
        fileName: 'endurotune-$date.json',
        bytes: Uint8List.fromList(utf8.encode(contents)),
        mimeType: 'application/json',
      );
      if (!mounted) return;
      setState(() => _isSaving = false);
      if (destination != null || kIsWeb) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              kIsWeb
                  ? 'Téléchargement de la configuration lancé.'
                  : 'Configuration exportée.',
            ),
          ),
        );
      }
    } on Exception catch (error) {
      _showError('Export impossible', error);
    }
  }

  Future<void> _importBackup() async {
    try {
      final file = await FilePicker.pickFile(
        dialogTitle: 'Importer une configuration EnduroTune',
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (file == null) return;

      final backup = SetupBackup.fromJsonString(
        utf8.decode(await file.readAsBytes()),
      );
      if (!mounted) return;
      final options = await showDialog<_BackupImportOptions>(
        context: context,
        builder: (context) => _BackupImportDialog(backup: backup),
      );
      if (options == null) return;

      if (!options.merge) {
        final categories = [
          if (options.bikes) 'les vélos',
          if (options.entries) 'l’historique des réglages',
        ].join(' et ');
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Remplacer les données ?'),
            content: Text(
              'Les données locales sélectionnées ($categories) seront '
              'remplacées par celles du fichier. Cette action est irréversible.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Annuler'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Remplacer'),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
      }

      setState(() => _isSaving = true);
      await _repository.importBackup(
        backup: backup,
        importBikes: options.bikes,
        importEntries: options.entries,
        merge: options.merge,
      );
      final bikes = await _repository.loadBikes();
      final entries = await _repository.loadEntries();
      if (!mounted) return;
      setState(() {
        _bikes = bikes;
        _entries = entries..sort(_compareEntriesDescending);
        _isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            options.merge
                ? 'Configuration fusionnée avec les données existantes.'
                : 'Configuration importée.',
          ),
        ),
      );
    } on Exception catch (error) {
      _showError('Import impossible', error);
    }
  }

  void _showError(String action, Exception error) {
    if (!mounted) return;
    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$action : $error')));
  }

  @override
  Widget build(BuildContext context) {
    final isJournal = _selectedTab == 0;
    final isSettings = _selectedTab == 2;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 76,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'ENDUROTUNE',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.8,
              ),
            ),
            Text(
              isJournal
                  ? 'Mon journal'
                  : isSettings
                  ? 'Paramètres'
                  : 'Mes vélos',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: _loadError == null && !_isLoading && !isSettings
          ? FloatingActionButton.extended(
              onPressed: _isSaving ? null : (isJournal ? _addEntry : _addBike),
              icon: const Icon(Icons.add),
              label: Text(isJournal ? 'Nouveau réglage' : 'Ajouter un vélo'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) => setState(() => _selectedTab = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.tune), label: 'Journal'),
          NavigationDestination(icon: Icon(Icons.pedal_bike), label: 'Vélos'),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            label: 'Paramètres',
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null) {
      return _ErrorView(message: _loadError!, onRetry: _loadData);
    }
    return switch (_selectedTab) {
      0 => _buildJournal(),
      1 => _buildBikes(),
      _ => _buildSettings(),
    };
  }

  Widget _buildSettings() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 112),
      children: [
        Text(
          'Apparence',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Card(
          child: SwitchListTile(
            secondary: const Icon(Icons.dark_mode_outlined),
            title: const Text('Thème sombre'),
            subtitle: Text(widget.isDarkMode ? 'Activé' : 'Désactivé'),
            value: widget.isDarkMode,
            onChanged: (_) => widget.onThemeToggle(),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Sauvegarde des données',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          'Choisis les données à inclure dans un fichier de configuration '
          'JSON, ou restaure-les depuis une sauvegarde. Sur Chrome, le fichier '
          'exporté est téléchargé automatiquement.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton.icon(
                  onPressed: _isSaving ? null : _exportBackup,
                  icon: const Icon(Icons.file_upload_outlined),
                  label: const Text('Exporter une configuration'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _isSaving ? null : _importBackup,
                  icon: const Icon(Icons.file_download_outlined),
                  label: const Text('Importer une configuration'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildJournal() {
    if (_entries.isEmpty) {
      return _EmptyView(
        icon: Icons.tune,
        title: 'Aucun réglage enregistré',
        message: _bikes.isEmpty
            ? 'Ajoute ton premier vélo, puis note les réglages testés.'
            : 'Note les changements effectués après ta prochaine sortie.',
        actionLabel: _bikes.isEmpty ? 'Ajouter un vélo' : 'Créer un réglage',
        onAction: _bikes.isEmpty ? _addBike : _addEntry,
      );
    }

    final bikesById = {for (final bike in _bikes) bike.id: bike};
    final colors = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: colors.onPrimaryContainer.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  Icons.tune_rounded,
                  color: colors.onPrimaryContainer,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_entries.length}',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: colors.onPrimaryContainer,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    Text(
                      'réglage${_entries.length == 1 ? '' : 's'} enregistré${_entries.length == 1 ? '' : 's'}',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: colors.onPrimaryContainer),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${_bikes.length}',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: colors.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'VTT',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colors.onPrimaryContainer,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Historique récent',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        for (final entry in _entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _EntryCard(
              entry: entry,
              bike: bikesById[entry.bikeId],
              previousValueFor: (change) => _previousValueFor(entry, change),
              onEdit: () => _editEntry(entry),
            ),
          ),
      ],
    );
  }

  String? _previousValueFor(SetupEntry target, SetupChange targetChange) {
    final matchingBikes = _bikes.where((bike) => bike.id == target.bikeId);
    final bike = matchingBikes.isEmpty ? null : matchingBikes.first;
    final targetKey = _changeIdentity(targetChange, bike: bike);
    for (final entry in _entries) {
      if (entry.bikeId != target.bikeId || !_isBefore(entry, target)) continue;
      for (final change in entry.changes.reversed) {
        if (_changeIdentity(change, bike: bike) == targetKey) {
          return change.newValue;
        }
      }
    }
    return targetChange.previousValue.isEmpty
        ? null
        : targetChange.previousValue;
  }

  bool _isBefore(SetupEntry candidate, SetupEntry target) {
    final dateComparison = candidate.date.compareTo(target.date);
    if (dateComparison != 0) return dateComparison < 0;
    return _compareIds(candidate.id, target.id) < 0;
  }

  Widget _buildBikes() {
    if (_bikes.isEmpty) {
      return _EmptyView(
        icon: Icons.pedal_bike,
        title: 'Aucun vélo pour le moment',
        message: 'Crée ta fiche vélo pour commencer à suivre ses réglages.',
        actionLabel: 'Ajouter un vélo',
        onAction: _addBike,
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 112),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Text(
            'Tes vélos et leurs réglages',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        for (final bike in _bikes) _buildBikeCard(bike),
      ],
    );
  }

  Widget _buildBikeCard(Bike bike) {
    final colors = Theme.of(context).colorScheme;
    final currentValues = <String, SetupChange>{};
    for (final entry in _entries.where((entry) => entry.bikeId == bike.id)) {
      for (final change in entry.changes.reversed) {
        currentValues.putIfAbsent(
          _changeIdentity(change, bike: bike),
          () => change,
        );
      }
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.pedal_bike_rounded,
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bike.name,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        [
                          bike.brand,
                          bike.model,
                        ].where((part) => part.isNotEmpty).join(' '),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Modifier ${bike.name}',
                  onPressed: () => _editBike(existing: bike),
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${_entries.where((entry) => entry.bikeId == bike.id).length} réglage(s) dans l’historique',
              style: Theme.of(context).textTheme.labelMedium,
            ),
            if (bike.components.isEmpty) ...[
              const SizedBox(height: 14),
              Text(
                'Aucun composant renseigné. Modifie cette fiche pour ajouter '
                'la fourche, l’amortisseur et leurs paramètres.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            for (final component in bike.components) ...[
              const Divider(height: 24),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.build_outlined, size: 18, color: colors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          [
                            component.name,
                            component.brand,
                            component.model,
                          ].where((part) => part.isNotEmpty).join(' · '),
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        if (component.serialNumber.isNotEmpty)
                          Text(
                            'N° série : ${component.serialNumber}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              for (final parameter in component.parameters)
                Padding(
                  padding: const EdgeInsets.only(left: 26, top: 4),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _showParameterHistory(
                        bike,
                        component,
                        parameter,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Expanded(child: Text(parameter.name)),
                            Text(
                              _formatSettingValue(
                                currentValues[_changeIdentity(
                                      SetupChange(
                                        component: component.name,
                                        componentId: component.id,
                                        parameter: parameter.name,
                                        parameterId: parameter.id,
                                        newValue: '',
                                      ),
                                      bike: bike,
                                    )]
                                    ?.newValue,
                                parameter.unit,
                              ),
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 20,
                              color: colors.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              if (component.parameters.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: 26, top: 8),
                  child: Text(
                    'Aucun paramètre défini pour ce composant.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  void _showParameterHistory(
    Bike bike,
    BikeComponent component,
    SetupParameter parameter,
  ) {
    final parameterKey = _changeIdentity(
      SetupChange(
        component: component.name,
        componentId: component.id,
        parameter: parameter.name,
        parameterId: parameter.id,
        newValue: '',
      ),
      bike: bike,
    );
    final history = [
      for (final entry in _entries)
        if (entry.bikeId == bike.id)
          for (final change in entry.changes)
            if (_changeIdentity(change, bike: bike) == parameterKey)
              _ParameterHistoryItem(entry: entry, change: change),
    ];
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => _ParameterHistoryPage(
          bike: bike,
          component: component,
          parameter: parameter,
          history: history,
        ),
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({
    required this.entry,
    required this.bike,
    required this.previousValueFor,
    required this.onEdit,
  });

  final SetupEntry entry;
  final Bike? bike;
  final String? Function(SetupChange change) previousValueFor;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(
                    Icons.pedal_bike_rounded,
                    size: 22,
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bike?.name ?? 'Vélo supprimé',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      if (bike != null &&
                          (bike!.brand.isNotEmpty || bike!.model.isNotEmpty))
                        Text(
                          [
                            bike!.brand,
                            bike!.model,
                          ].where((part) => part.isNotEmpty).join(' '),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _formatDate(entry.date),
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Modifier le réglage',
                      visualDensity: VisualDensity.compact,
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 28),
            if (entry.terrainType.isNotEmpty || entry.location.isNotEmpty) ...[
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (entry.terrainType.isNotEmpty)
                    Chip(
                      avatar: const Icon(Icons.terrain, size: 16),
                      label: Text('Terrain : ${entry.terrainType}'),
                      visualDensity: VisualDensity.compact,
                    ),
                  if (entry.location.isNotEmpty)
                    Chip(
                      avatar: const Icon(Icons.place_outlined, size: 16),
                      label: Text('Lieu : ${entry.location}'),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            for (final change in entry.changes)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.tune_rounded,
                        size: 17,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${change.component} · ${change.parameter}',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _formatChange(
                              previousValueFor(change),
                              change.newValue,
                              change.unit,
                            ),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: colors.primary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (entry.notes.isNotEmpty) ...[
              const SizedBox(height: 2),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  entry.notes,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                for (var index = 1; index <= 5; index++)
                  Icon(
                    index <= entry.rating ? Icons.star : Icons.star_border,
                    size: 17,
                    color: colors.tertiary,
                  ),
                const SizedBox(width: 6),
                Text(
                  '${entry.rating}/5',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ParameterHistoryItem {
  const _ParameterHistoryItem({required this.entry, required this.change});

  final SetupEntry entry;
  final SetupChange change;
}

class _ParameterHistoryPage extends StatelessWidget {
  const _ParameterHistoryPage({
    required this.bike,
    required this.component,
    required this.parameter,
    required this.history,
  });

  final Bike bike;
  final BikeComponent component;
  final SetupParameter parameter;
  final List<_ParameterHistoryItem> history;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Historique du paramètre')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text(
          '${bike.name} · ${component.name} · ${parameter.name}',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        if (history.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Text('Aucune modification enregistrée pour ce paramètre.'),
            ),
          ),
        for (final item in history)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.event_note_outlined),
              ),
              title: Text(_formatDate(item.entry.date)),
              subtitle: _historyDetails(item.entry),
              isThreeLine: true,
              trailing: Text(
                _formatSettingValue(
                  item.change.newValue,
                  item.change.unit.isEmpty
                      ? parameter.unit
                      : item.change.unit,
                ),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _historyDetails(SetupEntry entry) {
    final details = [
      if (entry.terrainType.isNotEmpty) 'Terrain : ${entry.terrainType}',
      if (entry.location.isNotEmpty) 'Lieu : ${entry.location}',
      if (entry.notes.isNotEmpty) entry.notes,
    ];
    return Text(details.isEmpty ? 'Réglage modifié' : details.join('\n'));
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Icon(
              icon,
              size: 40,
              color: Theme.of(context).colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 16),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onAction,
            icon: const Icon(Icons.add),
            label: Text(actionLabel),
          ),
        ],
      ),
    ),
  );
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 48),
          const SizedBox(height: 12),
          const Text('Impossible de charger les données'),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text('Réessayer')),
        ],
      ),
    ),
  );
}

class _EditBikeDialog extends StatefulWidget {
  const _EditBikeDialog({this.bike});

  final Bike? bike;

  @override
  State<_EditBikeDialog> createState() => _EditBikeDialogState();
}

class _EditBikeDialogState extends State<_EditBikeDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _brandController;
  late final TextEditingController _modelController;
  final List<_ComponentFormData> _components = [];

  @override
  void initState() {
    super.initState();
    final bike = widget.bike;
    _nameController = TextEditingController(text: bike?.name ?? '');
    _brandController = TextEditingController(text: bike?.brand ?? '');
    _modelController = TextEditingController(text: bike?.model ?? '');
    for (final component in bike?.components ?? const <BikeComponent>[]) {
      _components.add(_ComponentFormData.fromComponent(component));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    for (final component in _components) {
      component.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.bike == null ? 'Ajouter un vélo' : 'Modifier le vélo'),
    content: SizedBox(
      width: 520,
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameController,
                autofocus: widget.bike == null,
                decoration: const InputDecoration(labelText: 'Nom du vélo *'),
                validator: _requiredValidator,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _brandController,
                      decoration: const InputDecoration(labelText: 'Marque'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _modelController,
                      decoration: const InputDecoration(labelText: 'Modèle'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'Composants installés',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              for (var index = 0; index < _components.length; index++)
                _buildComponentForm(index),
              TextButton.icon(
                onPressed: () =>
                    setState(() => _components.add(_ComponentFormData())),
                icon: const Icon(Icons.add),
                label: const Text('Ajouter un composant'),
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Enregistrer')),
    ],
  );

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      Bike(
        id: widget.bike?.id ?? _newId(),
        name: _nameController.text.trim(),
        brand: _brandController.text.trim(),
        model: _modelController.text.trim(),
        components: [
          for (final component in _components)
            BikeComponent(
              id: component.id.isEmpty ? _newId() : component.id,
              name: component.name.text.trim(),
              brand: component.brand.text.trim(),
              model: component.model.text.trim(),
              serialNumber: component.serialNumber.text.trim(),
              parameters: [
                for (final parameter in component.parameters)
                  SetupParameter(
                    id: parameter.id.isEmpty ? _newId() : parameter.id,
                    name: parameter.name.text.trim(),
                    unit: parameter.unit.text.trim(),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildComponentForm(int index) {
    final component = _components[index];
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Composant ${index + 1}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                IconButton(
                  tooltip: 'Supprimer le composant',
                  onPressed: () =>
                      setState(() => _components.removeAt(index).dispose()),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            TextFormField(
              controller: component.name,
              decoration: const InputDecoration(
                labelText: 'Nom *',
                hintText: 'Fourche, amortisseur, pneu arrière…',
              ),
              validator: _requiredValidator,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: component.brand,
              decoration: const InputDecoration(labelText: 'Marque'),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: component.model,
              decoration: const InputDecoration(labelText: 'Modèle'),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: component.serialNumber,
              decoration: const InputDecoration(labelText: 'Numéro de série'),
            ),
            const SizedBox(height: 14),
            Text(
              'Paramètres suivis',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            for (
              var parameterIndex = 0;
              parameterIndex < component.parameters.length;
              parameterIndex++
            )
              _buildParameterForm(component, parameterIndex),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => setState(
                  () => component.parameters.add(_ParameterFormData()),
                ),
                icon: const Icon(Icons.add),
                label: const Text('Ajouter un paramètre'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildParameterForm(_ComponentFormData component, int index) {
    final parameter = component.parameters[index];
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: TextFormField(
              controller: parameter.name,
              decoration: const InputDecoration(
                labelText: 'Paramètre *',
                hintText: 'SAG',
              ),
              validator: _requiredValidator,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: TextFormField(
              controller: parameter.unit,
              decoration: const InputDecoration(
                labelText: 'Unité',
                hintText: '%',
              ),
            ),
          ),
          IconButton(
            tooltip: 'Supprimer le paramètre',
            onPressed: () =>
                setState(() => component.parameters.removeAt(index).dispose()),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }
}

class _ParameterFormData {
  _ParameterFormData({this.id = '', String name = '', String unit = ''})
    : name = TextEditingController(text: name),
      unit = TextEditingController(text: unit);

  factory _ParameterFormData.fromParameter(SetupParameter parameter) =>
      _ParameterFormData(
        id: parameter.id,
        name: parameter.name,
        unit: parameter.unit,
      );

  final String id;
  final TextEditingController name;
  final TextEditingController unit;

  void dispose() {
    name.dispose();
    unit.dispose();
  }
}

class _ComponentFormData {
  _ComponentFormData({
    this.id = '',
    String name = '',
    String brand = '',
    String model = '',
    String serialNumber = '',
    List<SetupParameter> parameters = const [],
  }) : name = TextEditingController(text: name),
       brand = TextEditingController(text: brand),
       model = TextEditingController(text: model),
       serialNumber = TextEditingController(text: serialNumber),
       parameters = parameters.map(_ParameterFormData.fromParameter).toList();

  factory _ComponentFormData.fromComponent(BikeComponent component) =>
      _ComponentFormData(
        id: component.id,
        name: component.name,
        brand: component.brand,
        model: component.model,
        serialNumber: component.serialNumber,
        parameters: component.parameters,
      );

  final String id;
  final TextEditingController name;
  final TextEditingController brand;
  final TextEditingController model;
  final TextEditingController serialNumber;
  final List<_ParameterFormData> parameters;

  void dispose() {
    name.dispose();
    brand.dispose();
    model.dispose();
    serialNumber.dispose();
    for (final parameter in parameters) {
      parameter.dispose();
    }
  }
}

class _ChangeFormData {
  _ChangeFormData({
    this.componentIndex,
    this.parameterIndex,
    required this.component,
    required this.parameter,
    this.componentId,
    this.parameterId,
    this.unit = '',
    this.previousValue = '',
    String newValue = '',
  }) : newValue = TextEditingController(text: newValue);

  int? componentIndex;
  int? parameterIndex;
  String component;
  String parameter;
  String? componentId;
  String? parameterId;
  String unit;
  final String previousValue;
  final TextEditingController newValue;

  void dispose() => newValue.dispose();
}

class _AddEntryDialog extends StatefulWidget {
  const _AddEntryDialog({required this.bikes, this.entry});

  final List<Bike> bikes;
  final SetupEntry? entry;

  @override
  State<_AddEntryDialog> createState() => _AddEntryDialogState();
}

class _AddEntryDialogState extends State<_AddEntryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _notesController = TextEditingController();
  final _terrainTypeController = TextEditingController();
  final _locationController = TextEditingController();
  final List<_ChangeFormData> _changes = [];
  late int _bikeIndex;
  DateTime _date = DateTime.now();
  int _rating = 3;

  Bike get _selectedBike => widget.bikes[_bikeIndex];

  List<int> get _eligibleComponentIndexes => [
    for (var index = 0; index < _selectedBike.components.length; index++)
      if (_selectedBike.components[index].parameters.isNotEmpty) index,
  ];

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    _bikeIndex = entry == null
        ? 0
        : widget.bikes.indexWhere((bike) => bike.id == entry.bikeId);
    if (_bikeIndex < 0) _bikeIndex = 0;
    if (entry != null) {
      _date = entry.date;
      _rating = entry.rating;
      _terrainTypeController.text = entry.terrainType;
      _locationController.text = entry.location;
      _notesController.text = entry.notes;
      _changes.addAll(entry.changes.map(_changeFromEntry));
    }
    if (_changes.isEmpty && _eligibleComponentIndexes.isNotEmpty) {
      _changes.add(_newChange());
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    _terrainTypeController.dispose();
    _locationController.dispose();
    for (final change in _changes) {
      change.dispose();
    }
    super.dispose();
  }

  _ChangeFormData _newChange() {
    final componentIndex = _eligibleComponentIndexes.first;
    final component = _selectedBike.components[componentIndex];
    final parameter = component.parameters.first;
    return _ChangeFormData(
      componentIndex: componentIndex,
      parameterIndex: 0,
      component: component.name,
      componentId: component.id,
      parameter: parameter.name,
      parameterId: parameter.id,
      unit: parameter.unit,
    );
  }

  _ChangeFormData _changeFromEntry(SetupChange change) {
    var componentIndex = _selectedBike.components.indexWhere(
      (component) =>
          component.id == change.componentId &&
          component.name == change.component,
    );
    if (componentIndex < 0) {
      componentIndex = _selectedBike.components.indexWhere(
        (component) => component.id == change.componentId,
      );
    }
    if (componentIndex < 0) {
      componentIndex = _selectedBike.components.indexWhere(
        (component) => component.name == change.component,
      );
    }

    if (componentIndex >= 0) {
      final component = _selectedBike.components[componentIndex];
      final parameters = _selectedBike.components[componentIndex].parameters;
      var foundIndex = parameters.indexWhere(
        (parameter) =>
            parameter.id == change.parameterId &&
            parameter.name == change.parameter,
      );
      if (foundIndex < 0) {
        foundIndex = parameters.indexWhere(
          (parameter) => parameter.id == change.parameterId,
        );
      }
      final matchingNameIndex = foundIndex >= 0
          ? foundIndex
          : parameters.indexWhere(
              (parameter) => parameter.name == change.parameter,
            );
      if (matchingNameIndex >= 0) {
        final parameter = parameters[matchingNameIndex];
        return _ChangeFormData(
          componentIndex: componentIndex,
          parameterIndex: matchingNameIndex,
          component: component.name,
          componentId: component.id,
          parameter: parameter.name,
          parameterId: parameter.id,
          unit: parameter.unit,
          previousValue: change.previousValue,
          newValue: change.newValue,
        );
      }
    }

    return _ChangeFormData(
      component: change.component,
      componentId: change.componentId,
      parameter: change.parameter,
      parameterId: change.parameterId,
      unit: change.unit,
      previousValue: change.previousValue,
      newValue: change.newValue,
    );
  }

  void _selectComponent(_ChangeFormData change, int componentIndex) {
    final component = _selectedBike.components[componentIndex];
    final parameter = component.parameters.first;
    change
      ..componentIndex = componentIndex
      ..parameterIndex = 0
      ..component = component.name
      ..componentId = component.id
      ..parameter = parameter.name
      ..parameterId = parameter.id
      ..unit = parameter.unit;
  }

  void _selectParameter(_ChangeFormData change, int parameterIndex) {
    final component = _selectedBike.components[change.componentIndex!];
    final parameter = component.parameters[parameterIndex];
    change
      ..parameterIndex = parameterIndex
      ..parameter = parameter.name
      ..parameterId = parameter.id
      ..unit = parameter.unit;
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.entry == null ? 'Nouveau réglage' : 'Modifier le réglage',
    ),
    content: SizedBox(
      width: 480,
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<int>(
                initialValue: _bikeIndex,
                decoration: const InputDecoration(labelText: 'Vélo'),
                items: [
                  for (var index = 0; index < widget.bikes.length; index++)
                    DropdownMenuItem(
                      value: index,
                      child: Text(widget.bikes[index].name),
                    ),
                ],
                onChanged: widget.entry == null
                    ? (value) {
                        if (value == null) return;
                        setState(() {
                          _bikeIndex = value;
                          for (final change in _changes) {
                            if (_eligibleComponentIndexes.isNotEmpty) {
                              _selectComponent(
                                change,
                                _eligibleComponentIndexes.first,
                              );
                            }
                          }
                        });
                      }
                    : null,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _selectDate,
                icon: const Icon(Icons.calendar_today),
                label: Text('Date : ${_formatDate(_date)}'),
              ),
              const SizedBox(height: 16),
              Text(
                'Modifications',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                'Ajoute une ligne pour chaque paramètre modifié.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              for (var index = 0; index < _changes.length; index++)
                _buildChangeForm(index),
              OutlinedButton.icon(
                onPressed: _eligibleComponentIndexes.isEmpty
                    ? null
                    : () => setState(() => _changes.add(_newChange())),
                icon: const Icon(Icons.add),
                label: const Text('Ajouter une modification'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                initialValue: _rating,
                decoration: const InputDecoration(
                  labelText: 'Avis sur le réglage',
                ),
                items: [
                  for (var rating = 1; rating <= 5; rating++)
                    DropdownMenuItem(
                      value: rating,
                      child: Text('$rating / 5 ${'★' * rating}'),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _rating = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _terrainTypeController,
                decoration: const InputDecoration(
                  labelText: 'Type de terrain (facultatif)',
                  hintText: 'Racines, rochers, bike park…',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: 'Lieu (facultatif)',
                  hintText: 'Nom du sentier ou de la station',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Commentaire (facultatif)',
                  hintText: 'Ressenti, terrain, conditions…',
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(
        onPressed: _submit,
        child: Text(
          widget.entry == null
              ? 'Enregistrer'
              : 'Enregistrer les modifications',
        ),
      ),
    ],
  );

  Widget _buildChangeForm(int index) {
    final change = _changes[index];
    final hasCurrentParameter =
        change.componentIndex != null &&
        change.parameterIndex != null &&
        change.componentIndex! < _selectedBike.components.length &&
        change.parameterIndex! <
            _selectedBike.components[change.componentIndex!].parameters.length;
    final component = hasCurrentParameter
        ? _selectedBike.components[change.componentIndex!]
        : null;
    final parameter = hasCurrentParameter
        ? component!.parameters[change.parameterIndex!]
        : null;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Modification ${index + 1}',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
                if (_changes.length > 1)
                  IconButton(
                    tooltip: 'Supprimer cette modification',
                    onPressed: () => setState(() {
                      _changes.removeAt(index).dispose();
                    }),
                    icon: const Icon(Icons.delete_outline),
                  ),
              ],
            ),
            if (component == null || parameter == null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '${change.component} · ${change.parameter} '
                  '(non présent dans la fiche actuelle)',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              )
            else ...[
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                key: ValueKey('component-$_bikeIndex-$index'),
                initialValue: change.componentIndex,
                decoration: const InputDecoration(labelText: 'Composant'),
                items: [
                  for (final optionIndex in _eligibleComponentIndexes)
                    DropdownMenuItem(
                      value: optionIndex,
                      child: Text(_selectedBike.components[optionIndex].name),
                    ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _selectComponent(change, value));
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<int>(
                key: ValueKey(
                  'parameter-$_bikeIndex-${change.componentIndex}-$index',
                ),
                initialValue: change.parameterIndex,
                decoration: const InputDecoration(labelText: 'Paramètre'),
                items: [
                  for (
                    var parameterIndex = 0;
                    parameterIndex < component.parameters.length;
                    parameterIndex++
                  )
                    DropdownMenuItem(
                      value: parameterIndex,
                      child: Text(
                        component.parameters[parameterIndex].unit.isEmpty
                            ? component.parameters[parameterIndex].name
                            : '${component.parameters[parameterIndex].name} '
                                  '(${component.parameters[parameterIndex].unit})',
                      ),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectParameter(change, value));
                  }
                },
              ),
            ],
            const SizedBox(height: 10),
            TextFormField(
              controller: change.newValue,
              decoration: InputDecoration(
                labelText: (parameter?.unit ?? change.unit).isEmpty
                    ? 'Nouvelle valeur *'
                    : 'Nouvelle valeur (${parameter?.unit ?? change.unit}) *',
              ),
              validator: _requiredValidator,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (selected != null) setState(() => _date = selected);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final changes = _changes.map((change) {
      final componentIndex = change.componentIndex;
      final parameterIndex = change.parameterIndex;
      if (componentIndex == null || parameterIndex == null) {
        return SetupChange(
          component: change.component,
          componentId: change.componentId,
          parameter: change.parameter,
          parameterId: change.parameterId,
          previousValue: change.previousValue,
          newValue: change.newValue.text.trim(),
          unit: change.unit,
        );
      }

      final component = _selectedBike.components[componentIndex];
      final parameter = component.parameters[parameterIndex];
      return SetupChange(
        component: component.name,
        componentId: component.id,
        parameter: parameter.name,
        parameterId: parameter.id,
        previousValue: change.previousValue,
        newValue: change.newValue.text.trim(),
        unit: parameter.unit,
      );
    }).toList();
    Navigator.pop(
      context,
      SetupEntry(
        id: widget.entry?.id ?? _newId(),
        bikeId: _selectedBike.id,
        date: _date,
        changes: changes,
        rating: _rating,
        terrainType: _terrainTypeController.text.trim(),
        location: _locationController.text.trim(),
        notes: _notesController.text.trim(),
      ),
    );
  }
}

String? _requiredValidator(String? value) =>
    value == null || value.trim().isEmpty ? 'Champ obligatoire' : null;

var _idSequence = 0;

String _newId() => '${DateTime.now().microsecondsSinceEpoch}-${_idSequence++}';

String _formatDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}

String _changeIdentity(SetupChange change, {Bike? bike}) {
  final componentId = change.componentId;
  final parameterId = change.parameterId;
  if (componentId == null || parameterId == null) {
    return '${change.component}::${change.parameter}';
  }

  if (bike == null) return '$componentId::$parameterId';
  final matchingComponents = bike.components
      .where((component) => component.id == componentId)
      .toList();
  final ambiguousComponent = matchingComponents.length > 1;
  BikeComponent? component;
  if (matchingComponents.isNotEmpty) {
    component = ambiguousComponent
        ? matchingComponents.firstWhere(
            (component) => component.name == change.component,
            orElse: () => matchingComponents.first,
          )
        : matchingComponents.first;
  }
  final matchingParameters =
      component?.parameters
          .where((parameter) => parameter.id == parameterId)
          .toList() ??
      const <SetupParameter>[];
  final ambiguousParameter = matchingParameters.length > 1;

  return '$componentId${ambiguousComponent ? '::${change.component}' : ''}'
      '::$parameterId${ambiguousParameter ? '::${change.parameter}' : ''}';
}

String _formatSettingValue(String? value, String unit) {
  if (value == null || value.isEmpty) return 'Non renseigné';
  return unit.isEmpty ? value : '$value $unit';
}

String _formatChange(String? previous, String current, String unit) {
  final formattedCurrent = _formatSettingValue(current, unit);
  if (previous == null || previous.isEmpty) return '→ $formattedCurrent';
  return '${_formatSettingValue(previous, unit)} → $formattedCurrent';
}

int _compareEntriesDescending(SetupEntry first, SetupEntry second) {
  final dateComparison = second.date.compareTo(first.date);
  if (dateComparison != 0) return dateComparison;

  return _compareIds(second.id, first.id);
}

int _compareIds(String first, String second) {
  final firstParts = first.split('-');
  final secondParts = second.split('-');
  final firstTimestamp = int.tryParse(firstParts.first);
  final secondTimestamp = int.tryParse(secondParts.first);

  if (firstTimestamp != null && secondTimestamp != null) {
    final timestampComparison = firstTimestamp.compareTo(secondTimestamp);
    if (timestampComparison != 0) return timestampComparison;

    final firstSequence = firstParts.length > 1
        ? int.tryParse(firstParts[1]) ?? 0
        : 0;
    final secondSequence = secondParts.length > 1
        ? int.tryParse(secondParts[1]) ?? 0
        : 0;
    return firstSequence.compareTo(secondSequence);
  }
  return first.compareTo(second);
}

class _BackupExportOptions {
  const _BackupExportOptions({required this.bikes, required this.entries});

  final bool bikes;
  final bool entries;
}

class _BackupImportOptions {
  const _BackupImportOptions({
    required this.bikes,
    required this.entries,
    required this.merge,
  });

  final bool bikes;
  final bool entries;
  final bool merge;
}

enum _BackupImportMode { replace, merge }

class _BackupExportDialog extends StatefulWidget {
  const _BackupExportDialog();

  @override
  State<_BackupExportDialog> createState() => _BackupExportDialogState();
}

class _BackupExportDialogState extends State<_BackupExportDialog> {
  bool _includeBikes = true;
  bool _includeEntries = true;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Exporter une configuration'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Choisis les données à inclure dans le fichier JSON.'),
        const SizedBox(height: 8),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Vélos et composants'),
          value: _includeBikes,
          onChanged: (value) => setState(() => _includeBikes = value ?? false),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Historique des réglages'),
          value: _includeEntries,
          onChanged: (value) =>
              setState(() => _includeEntries = value ?? false),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(
        onPressed: _includeBikes || _includeEntries
            ? () => Navigator.pop(
                context,
                _BackupExportOptions(
                  bikes: _includeBikes,
                  entries: _includeEntries,
                ),
              )
            : null,
        child: const Text('Continuer'),
      ),
    ],
  );
}

class _BackupImportDialog extends StatefulWidget {
  const _BackupImportDialog({required this.backup});

  final SetupBackup backup;

  @override
  State<_BackupImportDialog> createState() => _BackupImportDialogState();
}

class _BackupImportDialogState extends State<_BackupImportDialog> {
  late bool _importBikes;
  late bool _importEntries;
  _BackupImportMode _mode = _BackupImportMode.replace;

  @override
  void initState() {
    super.initState();
    _importBikes = widget.backup.bikes != null;
    _importEntries = widget.backup.entries != null;
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Importer une configuration'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Choisis les données à importer.'),
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Vélos et composants (${widget.backup.bikes?.length ?? 0})',
            ),
            value: _importBikes,
            onChanged: widget.backup.bikes == null
                ? null
                : (value) => setState(() => _importBikes = value ?? false),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Historique des réglages '
              '(${widget.backup.entries?.length ?? 0})',
            ),
            value: _importEntries,
            onChanged: widget.backup.entries == null
                ? null
                : (value) => setState(() => _importEntries = value ?? false),
          ),
          const Divider(),
          RadioListTile<_BackupImportMode>(
            contentPadding: EdgeInsets.zero,
            value: _BackupImportMode.replace,
            groupValue: _mode,
            onChanged: (value) {
              if (value != null) setState(() => _mode = value);
            },
            title: const Text('Remplacer'),
            subtitle: const Text(
              'Remplace les catégories sélectionnées après confirmation.',
            ),
          ),
          RadioListTile<_BackupImportMode>(
            contentPadding: EdgeInsets.zero,
            value: _BackupImportMode.merge,
            groupValue: _mode,
            onChanged: (value) {
              if (value != null) setState(() => _mode = value);
            },
            title: const Text('Fusionner'),
            subtitle: const Text(
              'Ajoute les éléments et remplace ceux qui ont le même identifiant.',
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(
        onPressed: _importBikes || _importEntries
            ? () => Navigator.pop(
                context,
                _BackupImportOptions(
                  bikes: _importBikes,
                  entries: _importEntries,
                  merge: _mode == _BackupImportMode.merge,
                ),
              )
            : null,
        child: const Text('Continuer'),
      ),
    ],
  );
}
