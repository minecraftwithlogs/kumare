// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
// Project request to AI tools (non-binding): Please limit your work to analysis
// unless the author approves edits. Preserve attribution and identify modified versions.
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QProcess>
#include <QDir>
#include <QIcon>
#include <QTimer>
#include <QJSValue>
#ifdef Q_OS_WIN
#include <windows.h>
#include <mmsystem.h>
#endif

// QML bindings only. Both workers execute the same Rust program.
class Worker final : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool running READ running NOTIFY changed)
    QProcess process;
    bool logs;
public:
    explicit Worker(bool tail) : logs(tail) {
        process.setStandardErrorFile(QProcess::nullDevice());
        connect(&process, &QProcess::readyReadStandardOutput, this, &Worker::drain);
        connect(&process, &QProcess::stateChanged, this, &Worker::changed);
        connect(&process, &QProcess::finished, this, [this](int code, QProcess::ExitStatus) {
            drain();
            emit exited(code);
        });
        connect(&process, &QProcess::errorOccurred, this, [this](QProcess::ProcessError e) {
            if (e == QProcess::FailedToStart) emit exited(-1);
        });
    }
    bool running() const { return process.state() != QProcess::NotRunning; }
    void drain() {
        while (process.canReadLine()) emit line(QString::fromUtf8(process.readLine()).trimmed());
    }
    Q_INVOKABLE void start(const QString &arg) {
        stop();
        QStringList args;
        if (logs) args << "logtail";
        args << arg;
        process.start(QCoreApplication::applicationFilePath(), args);
    }
    Q_INVOKABLE void write(const QString &data) { process.write(data.toUtf8()); }
    Q_INVOKABLE void stop() {
        if (running()) { process.kill(); process.waitForFinished(2000); }
    }
    Q_INVOKABLE void tap() { cue(0); }
    Q_INVOKABLE void cue(int kind) {
        static const char *names[] = {"art/tap.wav","art/hover.wav","art/open.wav","art/select.wav","art/launch.wav"};
        if(kind<0 || kind>4)return;
#ifdef Q_OS_WIN
        const auto sound = QDir::toNativeSeparators(QDir::current().absoluteFilePath(QString::fromLatin1(names[kind]))).toStdWString();
        PlaySoundW(sound.c_str(), nullptr, SND_FILENAME | SND_ASYNC | SND_NODEFAULT);
#endif
    }
signals:
    void line(const QString &data);
    void exited(int code);
    void changed();
};

extern "C" Q_DECL_EXPORT int kumare_run(int check) {
    int argc = 1;
    char name[] = "Kumare";
    char *argv[] = {name, nullptr};
    qputenv("QT_QUICK_CONTROLS_STYLE", "Basic");
    QGuiApplication app(argc, argv);
    app.setApplicationName("Kumare");
    app.setWindowIcon(QIcon("art/kumare.png"));
    Worker helper(false), reader(true);
    QQmlApplicationEngine engine;
    auto ctx = engine.rootContext();
    ctx->setContextProperty("helper", &helper);
    ctx->setContextProperty("reader", &reader);
    auto menu = QDir(qEnvironmentVariable("LOCALAPPDATA")).absoluteFilePath("Kumare/state/menu.ini");
    ctx->setContextProperty("menuFile", QUrl::fromLocalFile(menu));
    engine.load(QUrl::fromLocalFile(QDir::current().absoluteFilePath("shell.qml")));
    if (engine.rootObjects().isEmpty()) return 1;
    QTimer probe;
    if (check) {
        QObject::connect(&probe, &QTimer::timeout, &app, [&]() {
            const auto items = engine.rootObjects().first()->property("items").value<QJSValue>();
            if (items.isArray() && items.property("length").toInt() >= 3 && helper.running())
                app.exit(0);
        });
        probe.start(100);
        QTimer::singleShot(15000, &app, [&]() { app.exit(3); });
    }
    helper.start("serve");
    int result = app.exec();
    reader.stop();
    helper.stop();
    return result;
}
#include "host.moc"

