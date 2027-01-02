// Заглушка единственной функции движка, на которую ссылается utils.cpp
// (CreateAndAttachConsole вызывает FlutterDesktopResyncOutputStreams): харнесс
// обновления (шаг 17) собирается с utils.cpp ради перекодировки строк и без
// движка. Консоль он не подключает — функция не вызывается. Объявлена с
// dllimport, поэтому вызов идёт через указатель __imp_…: определяются оба.
extern "C" {
typedef void (*FlutterResyncFn)();
void FlutterDesktopResyncOutputStreams() {}
extern FlutterResyncFn __imp_FlutterDesktopResyncOutputStreams;
}
FlutterResyncFn __imp_FlutterDesktopResyncOutputStreams = FlutterDesktopResyncOutputStreams;
