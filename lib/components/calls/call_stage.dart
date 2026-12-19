import 'package:flutter/widgets.dart';

/// Отступ «сцены» на десктопе от верха окна — под шапкой в две строки имени и
/// статус (повторяет геометрию `_stage` / `_Overlay` в call_view.dart). С
/// [notice] (в шапке есть строка пояснения, [CallNotice]) — ещё на строку ниже.
double stageTopOffset({required bool notice}) => 32 + 8 + 2 * 26 + 8 + 22 + 24 + (notice ? 26 : 0);

/// Куда что встаёт на экране звонка 1-на-1 (план 27). Без демонстрации — как
/// раньше: камера собеседника на главном экране, своя — в мини-окне (после
/// свапа — наоборот). Пока кто-то показывает экран ([screen]) — демонстрация
/// занимает главный экран ([stage] и [mainOn]) целиком, без обрезки, камера
/// собеседника — плитка у левого края ([peerTile]), своя — прежнее мини-окно;
/// свап не действует. В системном мини-окне ([pip]) — только демонстрация.
/// Чистая — покрыта тестом.
({bool stage, bool mainOn, bool swapped, bool peerTile}) callStageLayout({
  required bool screen,
  required bool isVideoCall,
  required bool swappedRequested,
  required bool localOn,
  required bool remoteOn,
  required bool pip,
}) {
  final stage = screen && isVideoCall;
  final swapped = swappedRequested && localOn && !pip && !stage;
  return (stage: stage, mainOn: stage || (swapped ? localOn : remoteOn), swapped: swapped, peerTile: stage && remoteOn && !pip);
}

/// Отступ плитки камеры собеседника от верха экрана: на десктопе — по верхнему
/// краю «сцены» ([stageTopOffset]), на телефоне — как у мини-окна своей камеры
/// (под шапкой с именем и статусом; [twoNameLines] и [notice] — шапка выше).
double stageTileTop({required bool desktop, required double safeTop, required bool twoNameLines, required bool notice}) =>
    desktop ? stageTopOffset(notice: notice) : safeTop + 128 + (twoNameLines ? 30 : 0) + (notice ? 24 : 0);

/// Включать ли автоскрытие панели и плавающих элементов сцены (шаг 14): на
/// мобильных — как раньше, на активном видео с картинкой на главном экране;
/// на десктопе — только пока главный экран занимает демонстрация ([stage],
/// плитки на ней, тап возвращает), вне сцены панель и плитки постоянны.
/// Чистая — покрыта тестом.
bool overlayAutoHides({required bool desktop, required bool stage, required bool mainOn, required bool active, required bool pip}) =>
    !pip && mainOn && active && (!desktop || stage);

/// Сцена демонстрации в групповом звонке (план 27): полоса над лентой плиток —
/// демонстрация целиком ([video], с `contain`) и подпись, кто показывает.
class GroupStage extends StatelessWidget {
  final Widget video;
  final String caption;

  const GroupStage({super.key, required this.video, required this.caption});

  static const height = 112.0;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      // По верху и ровно по высоте видеоряда: не растягивается, каким бы ни был родитель.
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: SizedBox(
          height: height,
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: Color(0xFF000000)),
                  video,
                  Positioned(left: 6, right: 6, bottom: 6, child: _Caption(caption)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Подпись сцены на тёмной плашке — читается поверх любой картинки.
class _Caption extends StatelessWidget {
  final String text;

  const _Caption(this.text);

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: const Color(0x99000000), borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Text(
          text,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 12),
        ),
      ),
    );
  }
}
