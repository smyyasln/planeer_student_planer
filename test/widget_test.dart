import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:ders_takip/main.dart';
import 'package:ders_takip/models/assignment.dart';
import 'package:ders_takip/models/course.dart';
import 'package:ders_takip/screens/home_screen.dart';
import 'package:ders_takip/services/database_helper.dart';

Finder _navTab(String label) {
  return find.descendant(
    of: find.byType(BottomNavigationBar),
    matching: find.text(label),
  );
}

void _expectStatValue(String statKey, int expectedValue) {
  final Finder cardFinder = find.byKey(ValueKey(statKey));
  expect(cardFinder, findsOneWidget);
  expect(
    find.descendant(of: cardFinder, matching: find.text('$expectedValue')),
    findsOneWidget,
  );
}

Future<void> _addCourseHelper(
  WidgetTester tester, {
  required String name,
  required String code,
}) async {
  await tester.tap(_navTab('Derslerim'));
  await tester.pumpAndSettle();

  await tester.tap(find.byType(FloatingActionButton));
  await tester.pumpAndSettle();

  await tester.enterText(find.widgetWithText(TextField, 'Ders Adı'), name);
  await tester.enterText(find.widgetWithText(TextField, 'Ders Kodu'), code);
  await tester.tap(find.text('Kaydet'));
  await tester.pumpAndSettle();
}

Future<void> _addAssignmentHelper(
  WidgetTester tester, {
  required String title,
  required String courseDropdownText,
}) async {
  await tester.tap(_navTab('Ödevlerim'));
  await tester.pumpAndSettle();

  await tester.tap(find.byType(FloatingActionButton));
  await tester.pumpAndSettle();

  await tester.enterText(
    find.widgetWithText(TextField, 'Ödev Başlığı'),
    title,
  );
  await tester.tap(find.byType(DropdownButton<String>));
  await tester.pumpAndSettle();
  await tester.tap(find.text(courseDropdownText).last);
  await tester.pumpAndSettle();

  await tester.tap(find.text('Kaydet'));
  await tester.pumpAndSettle();
}

void main() {
  final DatabaseHelper dbHelper = DatabaseHelper.instance;

  setUpAll(() {
    sqfliteFfiInit();
    // FakeAsync (testWidgets) icerisinde isolate kilitlenmesini onlemek icin
    // ayni isolate uzerinde calisan resmi FFI fabrikasi kullanilir.
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    // Her test icin tamamen bagimsiz yeni bir bellek ici (:memory:) SQLite olustur
    await dbHelper.setCustomDatabasePath(inMemoryDatabasePath);
  });

  tearDown(() async {
    await dbHelper.close();
  });

  testWidgets('Ders yonetimi, bos alan engelleme, sekme gecisleri ve SQLite yansimasi', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const DersTakipApp());
    await tester.pumpAndSettle();

    // Ana Sayfa acilisi, Planer basligi, logo ve bos durum mesajlari
    expect(find.text('Planer'), findsOneWidget);
    expect(find.text('Planer\'e Hoş Geldiniz'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(
      find.textContaining('Henüz yaklaşan bir ödev bulunmuyor.'),
      findsOneWidget,
    );

    await tester.tap(_navTab('Derslerim'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Henüz eklenmiş bir ders bulunmuyor.'),
      findsOneWidget,
    );

    // Bos ders adi ve kodu engellenmeli
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Ders Adı'), '   ');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Ders adı boş bırakılamaz.'), findsOneWidget);
    expect(find.text('Ders kodu boş bırakılamaz.'), findsOneWidget);

    await tester.tap(find.text('İptal'));
    await tester.pumpAndSettle();

    await _addCourseHelper(
      tester,
      name: 'Mobil Programlama',
      code: 'BLM305',
    );
    expect(find.text('Mobil Programlama'), findsOneWidget);
    expect(find.text('Ders Kodu: BLM305'), findsOneWidget);

    // Ders eklemenin SQLite'a yansidigini dogrula
    List<Course> dbCourses = await dbHelper.getCourses();
    expect(dbCourses.length, 1);
    expect(dbCourses.single.name, 'Mobil Programlama');
    expect(dbCourses.single.code, 'BLM305');

    // Silme ikonuna basildiginda onay penceresi acilmali
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(find.text('Dersi Silmek İstiyor Musunuz?'), findsOneWidget);
    expect(
      find.text(
        'Bu dersi sildiğinizde derse bağlı tüm ödevler de silinecektir. Bu işlem geri alınamaz.',
      ),
      findsOneWidget,
    );

    // Vazgec secildiginde dialog kapanmali ve ders korunmali
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(find.text('Dersi Silmek İstiyor Musunuz?'), findsNothing);
    expect(find.text('Mobil Programlama'), findsOneWidget);
    expect((await dbHelper.getCourses()).length, 1);

    // Onay verildiginde ders silinmeli ve SQLite'a yansimali
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Dersi Sil'));
    await tester.pumpAndSettle();
    expect(find.text('Mobil Programlama'), findsNothing);

    dbCourses = await dbHelper.getCourses();
    expect(dbCourses, isEmpty);
  });

  testWidgets(
    'Odevlerim: bos liste, dogrulamalar, tarih secimi, ekleme, duzenleme, tamamlama, silme ve SQLite yansimasi',
    (WidgetTester tester) async {
      await tester.pumpWidget(const DersTakipApp());
      await tester.pumpAndSettle();

      await tester.tap(_navTab('Ödevlerim'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Henüz eklenmiş bir ödev bulunmuyor.'),
        findsOneWidget,
      );

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('Ders Bulunamadı'), findsOneWidget);
      await tester.tap(find.text('Tamam'));
      await tester.pumpAndSettle();

      await _addCourseHelper(
        tester,
        name: 'Mobil Programlama',
        code: 'BLM305',
      );
      await _addCourseHelper(
        tester,
        name: 'Veri Yapıları',
        code: 'BLM201',
      );

      await tester.tap(_navTab('Ödevlerim'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      // Bos odev basligi ve zorunlu ders secimi kontrolu
      await tester.enterText(
        find.widgetWithText(TextField, 'Ödev Başlığı'),
        '   ',
      );
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.text('Ödev başlığı boş bırakılamaz.'), findsOneWidget);
      expect(find.text('Lütfen bir ders seçin.'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Ödev Başlığı'),
        'Flutter Arayüz Ödevi',
      );
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.text('Ödev başlığı boş bırakılamaz.'), findsNothing);
      expect(find.text('Lütfen bir ders seçin.'), findsOneWidget);

      await tester.tap(find.text('İptal'));
      await tester.pumpAndSettle();

      // Tarih secerek yeni odev ekleme
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Ödev Başlığı'),
        'Flutter Arayüz Ödevi',
      );

      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mobil Programlama (BLM305)').last);
      await tester.pumpAndSettle();

      final DateTime now = DateTime.now();
      final int pickedDay = now.day == 15 ? 16 : 15;
      final String expectedDate =
          '${pickedDay.toString().padLeft(2, '0')}.'
          '${now.month.toString().padLeft(2, '0')}.'
          '${now.year}';

      await tester.tap(find.text('Tarih Seç'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('$pickedDay'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text('Teslim: $expectedDate'), findsOneWidget);

      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();

      expect(find.text('Flutter Arayüz Ödevi'), findsOneWidget);
      expect(find.text('Ders: Mobil Programlama'), findsOneWidget);
      expect(find.text('Teslim Tarihi: $expectedDate'), findsOneWidget);
      expect(find.text('Bekliyor'), findsOneWidget);

      // Odev eklemenin SQLite'a yansidigini dogrula
      List<Assignment> dbAssignments = await dbHelper.getAssignments();
      expect(dbAssignments.length, 1);
      expect(dbAssignments.single.title, 'Flutter Arayüz Ödevi');
      expect(dbAssignments.single.isCompleted, isFalse);

      // Tamamlandi isaretleme ve SQLite yansimasi
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(find.text('Tamamlandı'), findsOneWidget);
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
      expect((await dbHelper.getAssignments()).single.isCompleted, isTrue);

      // Tamamlandi durumunu geri alma ve SQLite yansimasi
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(find.text('Bekliyor'), findsOneWidget);
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
      expect((await dbHelper.getAssignments()).single.isCompleted, isFalse);

      // Duzenleme ve SQLite yansimasi
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Ödev Başlığı'),
        'Ağaç Yapıları Ödevi',
      );
      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Veri Yapıları (BLM201)').last);
      await tester.pumpAndSettle();

      final int editedDay = pickedDay == 20 ? 21 : 20;
      final String expectedEditedDate =
          '${editedDay.toString().padLeft(2, '0')}.'
          '${now.month.toString().padLeft(2, '0')}.'
          '${now.year}';

      await tester.tap(find.text('Tarih Seç'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('$editedDay'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();

      expect(find.text('Ağaç Yapıları Ödevi'), findsOneWidget);
      expect(find.text('Ders: Veri Yapıları'), findsOneWidget);
      expect(find.text('Teslim Tarihi: $expectedEditedDate'), findsOneWidget);

      dbAssignments = await dbHelper.getAssignments();
      expect(dbAssignments.length, 1);
      expect(dbAssignments.single.title, 'Ağaç Yapıları Ödevi');

      // Silme iptali ve onayli silme (SQLite kontrolu ile)
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.text('İptal'));
      await tester.pumpAndSettle();
      expect(find.text('Ağaç Yapıları Ödevi'), findsOneWidget);
      expect((await dbHelper.getAssignments()).length, 1);

      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sil'));
      await tester.pumpAndSettle();
      expect(find.text('Ağaç Yapıları Ödevi'), findsNothing);
      expect(await dbHelper.getAssignments(), isEmpty);
    },
  );

  testWidgets(
    'Ana Sayfa (HomeScreen): sabit tarihlerle siralama, gecikmis odev, saat farki ve tamamlanmis filtreleme testi',
    (WidgetTester tester) async {
      const List<Course> testCourses = [
        Course(id: 'c1', name: 'Mobil Programlama', code: 'BLM305'),
        Course(id: 'c2', name: 'Algoritma Analizi', code: 'BLM302'),
      ];

      final DateTime fixedReferenceDate = DateTime(2026, 12, 15, 22, 30);

      final List<Assignment> testAssignments = [
        Assignment(
          id: 'a1',
          title: 'Uzak Tarihli Ödev',
          courseId: 'c1',
          dueDate: DateTime(2026, 12, 25, 9, 0),
          isCompleted: false,
        ),
        Assignment(
          id: 'a2',
          title: 'Gecikmiş Proje Raporu',
          courseId: 'c2',
          dueDate: DateTime(2026, 12, 10, 23, 59),
          isCompleted: false,
        ),
        Assignment(
          id: 'a3',
          title: 'Bugün Teslim Ödevi',
          courseId: 'c1',
          dueDate: DateTime(2026, 12, 15, 0, 0),
          isCompleted: false,
        ),
        Assignment(
          id: 'a4',
          title: 'Tamamlanmış Eski Ödev',
          courseId: 'c2',
          dueDate: DateTime(2026, 12, 12),
          isCompleted: true,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeScreen(
              courses: testCourses,
              assignments: testAssignments,
              referenceDate: fixedReferenceDate,
            ),
          ),
        ),
      );

      _expectStatValue('stat_total_courses', 2);
      _expectStatValue('stat_total_assignments', 4);
      _expectStatValue('stat_pending_assignments', 3);
      _expectStatValue('stat_completed_assignments', 1);

      await tester.drag(find.byType(ListView), const Offset(0, -250));
      await tester.pumpAndSettle();

      expect(find.text('Tamamlanmış Eski Ödev'), findsNothing);
      expect(find.text('Gecikmiş Proje Raporu'), findsOneWidget);
      expect(find.text('Bugün Teslim Ödevi'), findsOneWidget);
      expect(find.text('Uzak Tarihli Ödev'), findsOneWidget);

      expect(find.text('Gecikmiş'), findsOneWidget);
      expect(find.text('Bekliyor'), findsNWidgets(2));

      final double yOverdue = tester
          .getTopLeft(find.text('Gecikmiş Proje Raporu'))
          .dy;
      final double yToday = tester
          .getTopLeft(find.text('Bugün Teslim Ödevi'))
          .dy;
      final double yFuture = tester
          .getTopLeft(find.text('Uzak Tarihli Ödev'))
          .dy;

      expect(yOverdue, lessThan(yToday));
      expect(yToday, lessThan(yFuture));
    },
  );

  testWidgets(
    'Ana Sayfa uctan uca veri baglantisi: ekleme, tamamlama ve ders silme ile SQLite/RAM senkronizasyonu',
    (WidgetTester tester) async {
      await tester.pumpWidget(const DersTakipApp());
      await tester.pumpAndSettle();

      expect(find.text('Planer\'e Hoş Geldiniz'), findsOneWidget);
      expect(
        find.textContaining('Henüz ders eklemediniz.'),
        findsOneWidget,
      );
      expect(
        find.text('Henüz yaklaşan bir ödev bulunmuyor.'),
        findsOneWidget,
      );
      _expectStatValue('stat_total_courses', 0);
      _expectStatValue('stat_total_assignments', 0);
      _expectStatValue('stat_pending_assignments', 0);
      _expectStatValue('stat_completed_assignments', 0);

      await _addCourseHelper(
        tester,
        name: 'İşletim Sistemleri',
        code: 'BLM303',
      );
      await _addCourseHelper(
        tester,
        name: 'Bilgisayar Ağları',
        code: 'BLM307',
      );

      await _addAssignmentHelper(
        tester,
        title: 'Süreç Yönetimi Ödevi',
        courseDropdownText: 'İşletim Sistemleri (BLM303)',
      );
      await _addAssignmentHelper(
        tester,
        title: 'Soket Programlama Ödevi',
        courseDropdownText: 'Bilgisayar Ağları (BLM307)',
      );

      await tester.tap(_navTab('Ana Sayfa'));
      await tester.pumpAndSettle();
      _expectStatValue('stat_total_courses', 2);
      _expectStatValue('stat_total_assignments', 2);
      _expectStatValue('stat_pending_assignments', 2);
      _expectStatValue('stat_completed_assignments', 0);

      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(find.text('Süreç Yönetimi Ödevi'), findsOneWidget);
      expect(find.text('Soket Programlama Ödevi'), findsOneWidget);

      await tester.tap(_navTab('Ödevlerim'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox).last);
      await tester.pumpAndSettle();

      await tester.tap(_navTab('Ana Sayfa'));
      await tester.pumpAndSettle();
      _expectStatValue('stat_total_courses', 2);
      _expectStatValue('stat_total_assignments', 2);
      _expectStatValue('stat_pending_assignments', 1);
      _expectStatValue('stat_completed_assignments', 1);
      expect(find.text('Süreç Yönetimi Ödevi'), findsOneWidget);
      expect(find.text('Soket Programlama Ödevi'), findsNothing);

      // Ders silme onay penceresinde Vazgec secildiginde ders ve bagli odev korunmali
      await tester.tap(_navTab('Derslerim'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();
      expect(find.text('Dersi Silmek İstiyor Musunuz?'), findsOneWidget);
      await tester.tap(find.text('Vazgeç'));
      await tester.pumpAndSettle();
      expect((await dbHelper.getCourses()).length, 2);
      expect((await dbHelper.getAssignments()).length, 2);

      // Ders silme onaylandiginda bagli odev hem RAM'den hem SQLite'tan silinmeli
      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Dersi Sil'));
      await tester.pumpAndSettle();

      expect((await dbHelper.getCourses()).length, 1);
      expect((await dbHelper.getAssignments()).length, 1);
      expect(
        (await dbHelper.getAssignments()).single.title,
        'Soket Programlama Ödevi',
      );

      await tester.tap(_navTab('Ana Sayfa'));
      await tester.pumpAndSettle();
      _expectStatValue('stat_total_courses', 1);
      _expectStatValue('stat_total_assignments', 1);
      _expectStatValue('stat_pending_assignments', 0);
      _expectStatValue('stat_completed_assignments', 1);
      expect(find.text('Süreç Yönetimi Ödevi'), findsNothing);
      expect(
        find.text('Tüm ödevlerinizi tamamladınız! Bekleyen ödev bulunmuyor.'),
        findsOneWidget,
      );

      await tester.tap(_navTab('Ödevlerim'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sil'));
      await tester.pumpAndSettle();

      await tester.tap(_navTab('Ana Sayfa'));
      await tester.pumpAndSettle();
      _expectStatValue('stat_total_courses', 1);
      _expectStatValue('stat_total_assignments', 0);
      _expectStatValue('stat_pending_assignments', 0);
      _expectStatValue('stat_completed_assignments', 0);
      expect(
        find.text('Henüz yaklaşan bir ödev bulunmuyor.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Acilis yukleme durumu (CircularProgressIndicator) ve onceden kayitli verilerin yuklenmesi testi',
    (WidgetTester tester) async {
      // Uygulama acilmadan once SQLite veritabanina ders ve odevler ekle
      await dbHelper.insertCourse(
        const Course(
          id: 'pre_c1',
          name: 'Veritabanı Yönetim Sistemleri',
          code: 'BLM304',
        ),
      );
      await dbHelper.insertAssignment(
        Assignment(
          id: 'pre_a1',
          title: 'Normalizasyon Ödevi',
          courseId: 'pre_c1',
          dueDate: DateTime(2026, 12, 28),
          isCompleted: false,
        ),
      );
      await dbHelper.insertAssignment(
        Assignment(
          id: 'pre_a2',
          title: 'ER Tasarım Ödevi',
          courseId: 'pre_c1',
          dueDate: DateTime(2026, 12, 20),
          isCompleted: true,
        ),
      );

      // Ilk karede (yukleme tamamlanmadan) CircularProgressIndicator gosterilmeli,
      // yanlis bos liste icerigi gosterilmemeli
      await tester.pumpWidget(const DersTakipApp());
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(BottomNavigationBar), findsNothing);
      expect(
        find.text('Henüz yaklaşan bir ödev bulunmuyor.'),
        findsNothing,
      );

      // Yukleme tamamlandiginda kayitli ders ve odevler ekrana yansimali
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(BottomNavigationBar), findsOneWidget);

      _expectStatValue('stat_total_courses', 1);
      _expectStatValue('stat_total_assignments', 2);
      _expectStatValue('stat_pending_assignments', 1);
      _expectStatValue('stat_completed_assignments', 1);
      expect(find.text('Normalizasyon Ödevi'), findsOneWidget);
      expect(find.text('ER Tasarım Ödevi'), findsNothing);
    },
  );

  testWidgets(
    'Kalicilik (App Restart) ve hata guvenligi testi: yeniden baslatmada veriler korunur, DB hatasinda RAM bozulmaz',
    (WidgetTester tester) async {
      await tester.pumpWidget(const DersTakipApp());
      await tester.pumpAndSettle();

      // 1. Kullanici arayuzunden ders ve iki odev ekle, birini tamamlandi isaretle
      await _addCourseHelper(
        tester,
        name: 'Yazılım Mühendisliği',
        code: 'BLM309',
      );
      await _addAssignmentHelper(
        tester,
        title: 'Gereksinim Analizi Raporu',
        courseDropdownText: 'Yazılım Mühendisliği (BLM309)',
      );
      await _addAssignmentHelper(
        tester,
        title: 'UML Diyagram Ödevi',
        courseDropdownText: 'Yazılım Mühendisliği (BLM309)',
      );

      // Ilk odevi tamamlandi olarak isaretle
      await tester.tap(_navTab('Ödevlerim'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();

      // 2. Uygulamayi tamamen kapat (RAM state tamamen yok edilir, ayni SQLite DB acik kalir)
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();

      // 3. Uygulamayi sifirdan yeniden baslat
      await tester.pumpWidget(const DersTakipApp());
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.pumpAndSettle();

      // Ana Sayfa istatistikleri korunmus olmali (1 ders, 2 toplam, 1 bekleyen, 1 tamamlanan)
      _expectStatValue('stat_total_courses', 1);
      _expectStatValue('stat_total_assignments', 2);
      _expectStatValue('stat_pending_assignments', 1);
      _expectStatValue('stat_completed_assignments', 1);
      expect(find.text('UML Diyagram Ödevi'), findsOneWidget);

      // Derslerim sekmesinde ders korunmus olmali
      await tester.tap(_navTab('Derslerim'));
      await tester.pumpAndSettle();
      expect(find.text('Yazılım Mühendisliği'), findsOneWidget);

      // Odevlerim sekmesinde hem odevler hem tamamlanma durumu korunmus olmali
      await tester.tap(_navTab('Ödevlerim'));
      await tester.pumpAndSettle();
      expect(find.text('Gereksinim Analizi Raporu'), findsOneWidget);
      expect(find.text('UML Diyagram Ödevi'), findsOneWidget);
      expect(find.text('Tamamlandı'), findsOneWidget);
      expect(find.text('Bekliyor'), findsOneWidget);

      // 4. Veritabani yazma hatasi simule edildiginde RAM listesi degismemeli
      final Database db = await dbHelper.database;
      await db.execute('''
        CREATE TRIGGER simulate_course_insert_error
        BEFORE INSERT ON ${DatabaseHelper.tableCourses}
        BEGIN
          SELECT RAISE(ABORT, 'Simule edilen DB yazma hatasi');
        END;
      ''');

      await _addCourseHelper(
        tester,
        name: 'Kaydedilemeyecek Ders',
        code: 'ERR001',
      );

      // DB hatasi nedeniyle RAM listesine eklenmemis olmali
      expect(find.text('Kaydedilemeyecek Ders'), findsNothing);
      expect(find.text('Yazılım Mühendisliği'), findsOneWidget);
    },
  );

  testWidgets(
    'Kaydirma davranisi testi: StretchingOverscrollIndicator devre disidir, normal kaydirma calisir ve widget boyutlari esnemez',
    (WidgetTester tester) async {
      await dbHelper.insertCourse(
        const Course(
          id: 'sc_c1',
          name: 'Mobil Programlama',
          code: 'BLM305',
        ),
      );
      for (int i = 1; i <= 6; i++) {
        await dbHelper.insertAssignment(
          Assignment(
            id: 'sc_a$i',
            title: 'Kaydırma Test Ödevi $i',
            courseId: 'sc_c1',
            dueDate: DateTime(2026, 12, 20 + i),
          ),
        );
      }

      await tester.pumpWidget(const DersTakipApp());
      await tester.pumpAndSettle();

      // 1. Ana Sayfa, Derslerim ve Odevlerim ekranlarinda StretchingOverscrollIndicator bulunmamali
      expect(find.byType(StretchingOverscrollIndicator), findsNothing);

      final Finder welcomeTitleFinder = find.text('Planer\'e Hoş Geldiniz');
      final Finder welcomeCardFinder = find
          .ancestor(of: welcomeTitleFinder, matching: find.byType(Card))
          .first;
      final Size initialWelcomeCardSize = tester.getSize(welcomeCardFinder);
      final Size initialStatCardSize = tester.getSize(
        find.byKey(const ValueKey('stat_total_courses')),
      );

      // 2. Ust sinirda asagi dogru overscroll suruklemesi sirasinda kart boyutlari esnememeli
      final TestGesture overscrollGesture = await tester.startGesture(
        const Offset(200, 300),
      );
      await overscrollGesture.moveBy(const Offset(0, 250));
      await tester.pump(const Duration(milliseconds: 16));

      expect(tester.getSize(welcomeCardFinder), initialWelcomeCardSize);
      expect(
        tester.getSize(find.byKey(const ValueKey('stat_total_courses'))),
        initialStatCardSize,
      );
      await overscrollGesture.up();
      await tester.pumpAndSettle();

      // 3. Normal dikey kaydirma calismaya devam etmeli (alt elemanlar gorunur hale gelmeli)
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(find.text('Kaydırma Test Ödevi 6'), findsOneWidget);

      // 4. Derslerim ve Odevlerim sekmelerinde de StretchingOverscrollIndicator olmamali
      await tester.tap(_navTab('Derslerim'));
      await tester.pumpAndSettle();
      expect(find.byType(StretchingOverscrollIndicator), findsNothing);

      await tester.tap(_navTab('Ödevlerim'));
      await tester.pumpAndSettle();
      expect(find.byType(StretchingOverscrollIndicator), findsNothing);
    },
  );

  testWidgets(
    'Türkçe karakter desteği testi: giriş alanları, görüntüleme, SQLite kaydı ve yeniden başlatma kalıcılığı',
    (WidgetTester tester) async {
      await tester.pumpWidget(const DersTakipApp());
      await tester.pumpAndSettle();

      // Örnek Türkçe ders adları ve Türkçe karakterli ders kodlarıyla kayıt
      await _addCourseHelper(
        tester,
        name: 'Diş Hekimliği',
        code: 'DİŞ101',
      );
      await _addCourseHelper(
        tester,
        name: 'Çağrı Merkezi',
        code: 'ÇAĞ202',
      );

      // Örnek Türkçe ödev başlıklarıyla kayıt
      await _addAssignmentHelper(
        tester,
        title: 'İşletim Sistemleri',
        courseDropdownText: 'Diş Hekimliği (DİŞ101)',
      );
      await _addAssignmentHelper(
        tester,
        title: 'Öğrenci İşleri',
        courseDropdownText: 'Çağrı Merkezi (ÇAĞ202)',
      );

      // İkinci ödevi tüm küçük/büyük Türkçe harfleri içerecek şekilde düzenle
      await tester.tap(find.byIcon(Icons.edit_outlined).last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Ödev Başlığı'),
        'Öğrenci İşleri (çğıöşü ÇĞİÖŞÜ)',
      );
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();

      // Uygulamayı tamamen kapatıp (RAM sıfırlanır) yeniden başlat
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();

      await tester.pumpWidget(const DersTakipApp());
      await tester.pumpAndSettle();

      // 1. Ana Sayfa üzerinde Türkçe ders ve ödev metinlerinin bozulmadan görünmesi
      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(find.text('İşletim Sistemleri'), findsOneWidget);
      expect(find.text('Öğrenci İşleri (çğıöşü ÇĞİÖŞÜ)'), findsOneWidget);
      expect(find.text('Ders: Diş Hekimliği'), findsOneWidget);
      expect(find.text('Ders: Çağrı Merkezi'), findsOneWidget);

      // 2. Derslerim ekranında Türkçe karakterlerin korunması
      await tester.tap(_navTab('Derslerim'));
      await tester.pumpAndSettle();
      expect(find.text('Diş Hekimliği'), findsOneWidget);
      expect(find.text('Ders Kodu: DİŞ101'), findsOneWidget);
      expect(find.text('Çağrı Merkezi'), findsOneWidget);
      expect(find.text('Ders Kodu: ÇAĞ202'), findsOneWidget);

      // 3. Ödevlerim ekranında Türkçe karakterlerin korunması
      await tester.tap(_navTab('Ödevlerim'));
      await tester.pumpAndSettle();
      expect(find.text('İşletim Sistemleri'), findsOneWidget);
      expect(find.text('Öğrenci İşleri (çğıöşü ÇĞİÖŞÜ)'), findsOneWidget);

      // 4. SQLite veritabanından doğrudan okunan satırlarda karakter kaybı olmaması
      final List<Course> coursesInDb = await dbHelper.getCourses();
      final List<Assignment> assignmentsInDb = await dbHelper.getAssignments();
      expect(coursesInDb.map((c) => c.name), containsAll(['Diş Hekimliği', 'Çağrı Merkezi']));
      expect(coursesInDb.map((c) => c.code), containsAll(['DİŞ101', 'ÇAĞ202']));
      expect(
        assignmentsInDb.map((a) => a.title),
        containsAll(['İşletim Sistemleri', 'Öğrenci İşleri (çğıöşü ÇĞİÖŞÜ)']),
      );
    },
  );

  testWidgets(
    'Ana Sayfa kalan teslim süresi testi: (X gün kaldı), (Bugün teslim), (X gün gecikti) ve dinamik gün geçişi',
    (WidgetTester tester) async {
      const List<Course> courses = [
        Course(id: 'c_tr', name: 'İşletim Sistemleri', code: 'BLM303'),
      ];

      final List<Assignment> assignments = [
        Assignment(
          id: 'a_3days',
          title: '3 Gün Sonraki Ödev',
          courseId: 'c_tr',
          // Saat sabah 08:00 olsa bile takvim günü farkı 3 gün olmalı
          dueDate: DateTime(2026, 12, 20, 8, 0),
        ),
        Assignment(
          id: 'a_1day',
          title: 'Yarınki Ödev',
          courseId: 'c_tr',
          // Gece 00:05 olsa bile 17 Aralık 23:50'ye göre 1 takvim günü kaldı yazmalı
          dueDate: DateTime(2026, 12, 18, 0, 5),
        ),
        Assignment(
          id: 'a_today',
          title: 'Bugünkü Ödev',
          courseId: 'c_tr',
          dueDate: DateTime(2026, 12, 17, 0, 0),
        ),
        Assignment(
          id: 'a_overdue',
          title: 'Geciken Ödev',
          courseId: 'c_tr',
          dueDate: DateTime(2026, 12, 15, 23, 59),
        ),
      ];

      // Referans gün: 17 Aralık 2026 saat 23:50
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeScreen(
              courses: courses,
              assignments: assignments,
              referenceDate: DateTime(2026, 12, 17, 23, 50),
            ),
          ),
        ),
      );

      await tester.drag(find.byType(ListView), const Offset(0, -250));
      await tester.pumpAndSettle();

      expect(find.text('15 Aralık 2026 (2 gün gecikti)'), findsOneWidget);
      expect(find.text('17 Aralık 2026 (Bugün teslim)'), findsOneWidget);
      expect(find.text('18 Aralık 2026 (1 gün kaldı)'), findsOneWidget);
      expect(find.text('20 Aralık 2026 (3 gün kaldı)'), findsOneWidget);

      // Ertesi gün (18 Aralık 2026) olduğunda kalan sürelerin dinamik güncellenmesi
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeScreen(
              courses: courses,
              assignments: assignments,
              referenceDate: DateTime(2026, 12, 18, 9, 0),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('15 Aralık 2026 (3 gün gecikti)'), findsOneWidget);
      expect(find.text('17 Aralık 2026 (1 gün gecikti)'), findsOneWidget);
      expect(find.text('18 Aralık 2026 (Bugün teslim)'), findsOneWidget);
      expect(find.text('20 Aralık 2026 (2 gün kaldı)'), findsOneWidget);
    },
  );

  group('SQLite Model toMap / fromMap ve tablo uyumluluk testleri', () {
    test('Course toMap ve Course.fromMap donusumu String alanlari korur', () {
      const Course original = Course(
        id: 'course_101',
        name: 'Veritabanı Yönetim Sistemleri',
        code: 'BLM304',
      );

      final Map<String, dynamic> map = original.toMap();
      expect(map['id'], 'course_101');
      expect(map['name'], 'Veritabanı Yönetim Sistemleri');
      expect(map['code'], 'BLM304');

      final Course restored = Course.fromMap(map);
      expect(restored.id, original.id);
      expect(restored.name, original.name);
      expect(restored.code, original.code);
    });

    test(
      'Assignment toMap ve Assignment.fromMap ISO-8601 DateTime ve 0/1 bool donusumunu dogru yapar',
      () {
        final DateTime due = DateTime(2026, 12, 24, 14, 30);

        final Assignment pending = Assignment(
          id: 'assign_1',
          title: 'ER Diyagramı Ödevi',
          courseId: 'course_101',
          dueDate: due,
          isCompleted: false,
        );

        final Map<String, dynamic> pendingMap = pending.toMap();
        expect(pendingMap['id'], 'assign_1');
        expect(pendingMap['title'], 'ER Diyagramı Ödevi');
        expect(pendingMap['course_id'], 'course_101');
        expect(pendingMap['due_date'], due.toIso8601String());
        expect(pendingMap['is_completed'], 0);

        final Assignment restoredPending = Assignment.fromMap(pendingMap);
        expect(restoredPending.id, 'assign_1');
        expect(restoredPending.title, 'ER Diyagramı Ödevi');
        expect(restoredPending.courseId, 'course_101');
        expect(restoredPending.dueDate, due);
        expect(restoredPending.isCompleted, isFalse);

        final Assignment completed = Assignment(
          id: 'assign_2',
          title: 'SQL Sorgu Ödevi',
          courseId: 'course_101',
          dueDate: due,
          isCompleted: true,
        );

        final Map<String, dynamic> completedMap = completed.toMap();
        expect(completedMap['is_completed'], 1);

        final Assignment restoredCompleted = Assignment.fromMap(completedMap);
        expect(restoredCompleted.isCompleted, isTrue);
      },
    );

    test(
      'Course ve Assignment haritalari DatabaseHelper SQLite tablolari ve ON DELETE CASCADE ile tam uyumludur',
      () async {
        final Database db = await dbHelper.database;

        const Course course = Course(
          id: 'c_sql_1',
          name: 'Mobil Programlama',
          code: 'BLM305',
        );
        final Assignment assignment = Assignment(
          id: 'a_sql_1',
          title: 'SQLite Entegrasyon Ödevi',
          courseId: course.id,
          dueDate: DateTime(2026, 12, 28),
          isCompleted: true,
        );

        await db.insert(DatabaseHelper.tableCourses, course.toMap());
        await db.insert(DatabaseHelper.tableAssignments, assignment.toMap());

        final List<Map<String, dynamic>> courseRows = await db.query(
          DatabaseHelper.tableCourses,
        );
        final List<Map<String, dynamic>> assignmentRows = await db.query(
          DatabaseHelper.tableAssignments,
        );

        expect(courseRows.length, 1);
        expect(assignmentRows.length, 1);

        final Course dbCourse = Course.fromMap(courseRows.first);
        final Assignment dbAssignment = Assignment.fromMap(
          assignmentRows.first,
        );

        expect(dbCourse.name, 'Mobil Programlama');
        expect(dbAssignment.title, 'SQLite Entegrasyon Ödevi');
        expect(dbAssignment.courseId, 'c_sql_1');
        expect(dbAssignment.dueDate, DateTime(2026, 12, 28));
        expect(dbAssignment.isCompleted, isTrue);

        await db.delete(
          DatabaseHelper.tableCourses,
          where: 'id = ?',
          whereArgs: [course.id],
        );
        final List<Map<String, dynamic>> remainingAssignments = await db.query(
          DatabaseHelper.tableAssignments,
        );
        expect(remainingAssignments, isEmpty);
      },
    );
  });

  group('DatabaseHelper CRUD, hata yonetimi, CASCADE ve izolasyon testleri', () {
    test('1. Ders ekleme, listeleme ve tekrarlanan ID engelleme', () async {
      expect(await dbHelper.getCourses(), isEmpty);

      const Course course1 = Course(
        id: 'c1',
        name: 'Mobil Programlama',
        code: 'BLM305',
      );
      const Course course2 = Course(
        id: 'c2',
        name: 'Veri Yapıları',
        code: 'BLM201',
      );

      await dbHelper.insertCourse(course1);
      await dbHelper.insertCourse(course2);

      final List<Course> courses = await dbHelper.getCourses();
      expect(courses.length, 2);
      expect(courses[0].id, 'c1');
      expect(courses[1].id, 'c2');

      const Course duplicateIdCourse = Course(
        id: 'c1',
        name: 'Farklı İsim',
        code: 'BLM999',
      );
      await expectLater(
        () => dbHelper.insertCourse(duplicateIdCourse),
        throwsA(isA<DatabaseException>()),
      );

      final List<Course> afterDuplicate = await dbHelper.getCourses();
      expect(afterDuplicate.length, 2);
      expect(afterDuplicate.first.name, 'Mobil Programlama');
    });

    test('2. Ders guncelleme ve silme', () async {
      const Course original = Course(
        id: 'c10',
        name: 'Algoritmalar',
        code: 'BLM202',
      );
      const Course other = Course(
        id: 'c20',
        name: 'Ağlar',
        code: 'BLM307',
      );

      await dbHelper.insertCourse(original);
      await dbHelper.insertCourse(other);

      const Course updated = Course(
        id: 'c10',
        name: 'İleri Algoritma Analizi',
        code: 'BLM302',
      );
      final int updatedRows = await dbHelper.updateCourse(updated);
      expect(updatedRows, 1);

      List<Course> courses = await dbHelper.getCourses();
      final Course fetched = courses.firstWhere((c) => c.id == 'c10');
      expect(fetched.name, 'İleri Algoritma Analizi');
      expect(fetched.code, 'BLM302');

      final int deletedRows = await dbHelper.deleteCourse('c10');
      expect(deletedRows, 1);

      courses = await dbHelper.getCourses();
      expect(courses.length, 1);
      expect(courses.single.id, 'c20');
    });

    test(
      '3. Odev ekleme, listeleme, tekrarlanan ID ve gecersiz courseId (FK) kontrolu',
      () async {
        const Course course = Course(
          id: 'c1',
          name: 'Mobil Programlama',
          code: 'BLM305',
        );
        await dbHelper.insertCourse(course);

        final Assignment a1 = Assignment(
          id: 'a1',
          title: 'SQLite Ödevi',
          courseId: 'c1',
          dueDate: DateTime(2026, 12, 22),
          isCompleted: false,
        );

        await dbHelper.insertAssignment(a1);
        final List<Assignment> assignments = await dbHelper.getAssignments();
        expect(assignments.length, 1);

        await expectLater(
          () => dbHelper.insertAssignment(a1),
          throwsA(isA<DatabaseException>()),
        );

        final Assignment orphanAssignment = Assignment(
          id: 'a_orphan',
          title: 'Sahipsiz Ödev',
          courseId: 'olmayan_ders_id',
          dueDate: DateTime(2026, 12, 25),
        );
        await expectLater(
          () => dbHelper.insertAssignment(orphanAssignment),
          throwsA(isA<DatabaseException>()),
        );
      },
    );

    test('4. Odev guncelleme (tamamlanma durumu dahil) ve silme', () async {
      const Course c1 = Course(id: 'c1', name: 'Mobil', code: 'BLM305');
      const Course c2 = Course(id: 'c2', name: 'Veritabanı', code: 'BLM304');
      await dbHelper.insertCourse(c1);
      await dbHelper.insertCourse(c2);

      final Assignment initial = Assignment(
        id: 'a100',
        title: 'İlk Başlık',
        courseId: 'c1',
        dueDate: DateTime(2026, 12, 20),
        isCompleted: false,
      );
      await dbHelper.insertAssignment(initial);

      final Assignment updated = Assignment(
        id: 'a100',
        title: 'Güncellenmiş Başlık',
        courseId: 'c2',
        dueDate: DateTime(2026, 12, 29),
        isCompleted: true,
      );
      expect(await dbHelper.updateAssignment(updated), 1);

      List<Assignment> list = await dbHelper.getAssignments();
      expect(list.single.title, 'Güncellenmiş Başlık');
      expect(list.single.courseId, 'c2');
      expect(list.single.isCompleted, isTrue);

      expect(await dbHelper.deleteAssignment('a100'), 1);
      expect(await dbHelper.getAssignments(), isEmpty);
    });

    test(
      '5. Bir ders silindiginde bagli odevlerin ON DELETE CASCADE ile silinmesi (diger derslerin korunmasi)',
      () async {
        const Course c1 = Course(id: 'c1', name: 'Mobil', code: 'BLM305');
        const Course c2 = Course(id: 'c2', name: 'Ağlar', code: 'BLM307');
        await dbHelper.insertCourse(c1);
        await dbHelper.insertCourse(c2);

        await dbHelper.insertAssignment(
          Assignment(
            id: 'a1',
            title: 'Mobil Ödev 1',
            courseId: 'c1',
            dueDate: DateTime(2026, 12, 20),
          ),
        );
        await dbHelper.insertAssignment(
          Assignment(
            id: 'a2',
            title: 'Mobil Ödev 2',
            courseId: 'c1',
            dueDate: DateTime(2026, 12, 23),
          ),
        );
        await dbHelper.insertAssignment(
          Assignment(
            id: 'a3',
            title: 'Ağlar Ödev 1',
            courseId: 'c2',
            dueDate: DateTime(2026, 12, 25),
          ),
        );

        await dbHelper.deleteCourse('c1');

        final List<Course> remainingCourses = await dbHelper.getCourses();
        final List<Assignment> remainingAssignments = await dbHelper
            .getAssignments();

        expect(remainingCourses.length, 1);
        expect(remainingCourses.single.id, 'c2');
        expect(remainingAssignments.length, 1);
        expect(remainingAssignments.single.id, 'a3');
      },
    );

    test(
      '6. Veritabani islemlerinin birbirini etkilememesi (test izolasyonu)',
      () async {
        expect(await dbHelper.getCourses(), isEmpty);
        expect(await dbHelper.getAssignments(), isEmpty);
      },
    );
  });
}
