import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/category_provider.dart';
import '../../providers/sync_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/transaction_provider.dart';
import 'categories_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _showAuthDialog(BuildContext context) async {
    final emailController = TextEditingController();
    final passController = TextEditingController();
    bool isRegister = false;
    bool isSubmitting = false;
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text(isRegister ? 'Hesap Oluştur' : 'Buluta Giriş Yap'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'E-posta',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Şifre',
                      prefixIcon: Icon(Icons.lock_outline_rounded),
                    ),
                  ),
                  if (errorText != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      errorText!,
                      style: const TextStyle(
                        color: AppColors.expense,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting
                      ? null
                      : () => setDialogState(() {
                            isRegister = !isRegister;
                            errorText = null;
                          }),
                  child: Text(isRegister ? 'Giriş Yap' : 'Kayıt Ol'),
                ),
                FilledButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          setDialogState(() {
                            isSubmitting = true;
                            errorText = null;
                          });
                          final syncProvider = context.read<SyncProvider>();
                          final err = isRegister
                              ? await syncProvider.register(
                                  emailController.text,
                                  passController.text,
                                )
                              : await syncProvider.signIn(
                                  emailController.text,
                                  passController.text,
                                );
                          if (!ctx.mounted) return;
                          if (err != null) {
                            setDialogState(() {
                              isSubmitting = false;
                              errorText = err;
                            });
                          } else {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Giriş başarılı! Verilerinizi senkronize edebilirsiniz.',
                                ),
                              ),
                            );
                          }
                        },
                  child: isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(isRegister ? 'Kayıt Ol' : 'Giriş'),
                ),
              ],
            );
          },
        );
      },
    );

    emailController.dispose();
    passController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeProvider = context.watch<ThemeProvider>();
    final syncProvider = context.watch<SyncProvider>();
    final txProvider = context.read<TransactionProvider>();
    final catProvider = context.read<CategoryProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          // Bulut Yedekleme & Firebase Kartı
          Text(
            'Bulut Yedekleme (Firebase)',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (syncProvider.isConfigured
                                  ? AppColors.primary
                                  : AppColors.warning)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          syncProvider.isSignedIn
                              ? Icons.cloud_done_outlined
                              : Icons.cloud_off_outlined,
                          color: syncProvider.isConfigured
                              ? AppColors.primary
                              : AppColors.warning,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              syncProvider.isSignedIn
                                  ? (syncProvider.currentUser?.email ??
                                      'Bağlı Hesap')
                                  : 'Misafir / Offline Mod',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              !syncProvider.isConfigured
                                  ? 'Firebase henüz bağlanmadı. Tüm verileriniz SQLite üzerinde güvenle saklanır.'
                                  : syncProvider.isSignedIn
                                      ? 'Senkronize bekleyen kayıt: ${syncProvider.pendingCount}'
                                      : 'İsterseniz giriş yapıp verilerinizi buluta yedekleyebilirsiniz.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (syncProvider.statusMessage != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      syncProvider.statusMessage!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  if (!syncProvider.isSignedIn)
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: syncProvider.isConfigured
                            ? () => _showAuthDialog(context)
                            : () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Firebase bağlantısı için README.md dosyasındaki flutterfire configure adımını tamamlayın.',
                                    ),
                                  ),
                                );
                              },
                        icon: const Icon(Icons.login_rounded, size: 18),
                        label: Text(
                          syncProvider.isConfigured
                              ? 'Giriş Yap / Kayıt Ol'
                              : 'Firebase Kurulumu Bekleniyor',
                        ),
                      ),
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: syncProvider.isSyncing
                                ? null
                                : () async {
                                    final res = await syncProvider.syncNow(
                                      onDataChanged: () async {
                                        await catProvider.loadCategories();
                                        await txProvider.loadTransactions();
                                      },
                                    );
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(content: Text(res.message)),
                                      );
                                    }
                                  },
                            icon: syncProvider.isSyncing
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.sync_rounded, size: 18),
                            label: const Text('Şimdi Senkronize Et'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: syncProvider.signOut,
                          child: const Text('Çıkış'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Yönetim
          Text(
            'Yönetim',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.category_outlined),
              title: const Text('Özel Kategori Yönetimi'),
              subtitle: const Text('Gelir ve gider kategorilerini düzenle'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CategoriesScreen()),
                );
              },
            ),
          ),
          const SizedBox(height: 20),

          // Görünüm / Tema
          Text(
            'Görünüm',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tema Tercihi',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('Sistem'),
                          icon: Icon(Icons.brightness_auto_outlined, size: 18),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('Açık'),
                          icon: Icon(Icons.light_mode_outlined, size: 18),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('Koyu'),
                          icon: Icon(Icons.dark_mode_outlined, size: 18),
                        ),
                      ],
                      selected: {themeProvider.themeMode},
                      onSelectionChanged: (s) =>
                          themeProvider.setThemeMode(s.first),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Veri Araçları
          Text(
            'Veri Araçları',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.auto_awesome_outlined),
                  title: const Text('Örnek Veri Yükle'),
                  subtitle: const Text(
                    'Grafikleri incelemek için son 3 aya ait örnek işlemler ekler',
                  ),
                  onTap: () async {
                    await txProvider.seedSampleData();
                    await syncProvider.refreshPendingCount();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Örnek işlemler başarıyla yüklendi.'),
                        ),
                      );
                    }
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.delete_sweep_outlined,
                    color: AppColors.expense,
                  ),
                  title: const Text(
                    'Tüm İşlemleri Temizle',
                    style: TextStyle(color: AppColors.expense),
                  ),
                  subtitle: const Text('Yerel SQLite üzerindeki tüm işlemleri siler'),
                  onTap: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Tüm İşlemleri Sil'),
                        content: const Text(
                          'Yerel veritabanındaki tüm gelir ve gider kayıtları kalıcı olarak silinecek. Emin misiniz?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Vazgeç'),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.expense,
                            ),
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Sil'),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      await txProvider.clearAllTransactions();
                      await syncProvider.refreshPendingCount();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Tüm işlemler temizlendi.'),
                          ),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
