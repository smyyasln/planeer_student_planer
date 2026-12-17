import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ders_takip/main.dart';
import 'package:ders_takip/models/assignment.dart';
import 'package:ders_takip/models/course.dart';
import 'package:ders_takip/screens/home_screen.dart';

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
  testWidgets('Ders yonetimi, bos alan engelleme ve sekme gecisleri testi', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const DersTakipApp());

    // Ana Sayfa acilisi ve bos durum mesajlari
    expect(find.text('DersTakip\'e Hoş Geldiniz'), findsOneWidget);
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

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(find.text('Mobil Programlama'), findsNothing);
  });

  testWidgets(
    'Odevlerim: bos liste, dogrulamalar, tarih secimi, ekleme, duzenleme, tamamlama ve silme testleri',
    (WidgetTester tester) async {
      await tester.pumpWidget(const DersTakipApp());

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

      // Tamamlandi isaretleme ve geri alma
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(find.text('Tamamlandı'), findsOneWidget);
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(find.text('Bekliyor'), findsOneWidget);
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);

      // Duzenleme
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

      // Silme iptali ve onayli silme
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.text('İptal'));
      await tester.pumpAndSettle();
      expect(find.text('Ağaç Yapıları Ödevi'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sil'));
      await tester.pumpAndSettle();
      expect(find.text('Ağaç Yapıları Ödevi'), findsNothing);
    },
  );

  testWidgets(
    'Ana Sayfa (HomeScreen): sabit tarihlerle siralama, gecikmis odev, saat farki ve tamamlanmis filtreleme testi',
    (WidgetTester tester) async {
      const List<Course> testCourses = [
        Course(id: 'c1', name: 'Mobil Programlama', code: 'BLM305'),
        Course(id: 'c2', name: 'Algoritma Analizi', code: 'BLM302'),
      ];

      // Referans tarih: 15.12.2026 saat 22:30 (geceye yakin bir saat)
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
          // Saat 00:00 olsa bile ayni takvim gunu oldugu icin gecikmis sayilmamali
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

      // Istatistik kartlarinin dogru hesaplanmasi (2 ders, 4 toplam, 3 bekleyen, 1 tamamlanan)
      _expectStatValue('stat_total_courses', 2);
      _expectStatValue('stat_total_assignments', 4);
      _expectStatValue('stat_pending_assignments', 3);
      _expectStatValue('stat_completed_assignments', 1);

      // Yaklasan Odevler bolumunu gorunur alana kaydir
      await tester.drag(find.byType(ListView), const Offset(0, -250));
      await tester.pumpAndSettle();

      // Tamamlanmis odev Yaklasan Odevler listesinde gosterilmemeli
      expect(find.text('Tamamlanmış Eski Ödev'), findsNothing);

      // Gecikmis ve bekleyen odevler listede olmali
      expect(find.text('Gecikmiş Proje Raporu'), findsOneWidget);
      expect(find.text('Bugün Teslim Ödevi'), findsOneWidget);
      expect(find.text('Uzak Tarihli Ödev'), findsOneWidget);

      // Yalnizca 10.12.2026 tarihli odev 'Gecikmiş' olmali; bugunku (15.12.2026 00:00) 'Bekliyor' kalmali
      expect(find.text('Gecikmiş'), findsOneWidget);
      expect(find.text('Bekliyor'), findsNWidgets(2));

      // Teslim tarihine gore en yakindan uzaga siralama kontrolu (dikey Y koordinati)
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
    'Ana Sayfa uctan uca veri baglantisi: ekleme, tamamlama ve ders silme ile istatistiklerin guncellenmesi',
    (WidgetTester tester) async {
      await tester.pumpWidget(const DersTakipApp());

      // 1. Hic ders ve odev yokken Ana Sayfa bos durum mesajlari ve 0 istatistikleri
      expect(find.text('DersTakip\'e Hoş Geldiniz'), findsOneWidget);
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

      // 2. Iki ders ve iki odev ekleyelim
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

      // Ana Sayfa istatistiklerinin guncellendigini dogrula (2 ders, 2 toplam, 2 bekleyen, 0 tamamlanan)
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

      // 3. Odevlerim sekmesinden ikinci odevi tamamlandi olarak isaretle
      await tester.tap(_navTab('Ödevlerim'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox).last);
      await tester.pumpAndSettle();

      // Ana Sayfada bekleyen=1, tamamlanan=1 olmali ve tamamlanan odev yaklasanlardan kalkmali
      await tester.tap(_navTab('Ana Sayfa'));
      await tester.pumpAndSettle();
      _expectStatValue('stat_total_courses', 2);
      _expectStatValue('stat_total_assignments', 2);
      _expectStatValue('stat_pending_assignments', 1);
      _expectStatValue('stat_completed_assignments', 1);
      expect(find.text('Süreç Yönetimi Ödevi'), findsOneWidget);
      expect(find.text('Soket Programlama Ödevi'), findsNothing);

      // 4. Derslerim sekmesinden İşletim Sistemleri dersini sil (bagli bekleyen odev de silinmeli)
      await tester.tap(_navTab('Derslerim'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();

      // Ana Sayfada ders=1, toplam odev=1, bekleyen=0, tamamlanan=1 olmali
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

      // 5. Kalan odevi Odevlerim sekmesinden silince Ana Sayfa toplam odev sayisi 0 olmali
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
}
