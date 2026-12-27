"""Kumare desktop host for Windows."""
import os
import sys
import winsound
from pathlib import Path
from PySide6.QtCore import QObject, QProcess, QUrl, Slot, Signal, Property
from PySide6.QtGui import QGuiApplication, QIcon
from PySide6.QtQml import QQmlApplicationEngine

BASE = Path(__file__).resolve().parent
os.chdir(BASE)
os.environ['QT_QUICK_CONTROLS_STYLE'] = 'Basic'
os.environ['PYTHONUTF8'] = '1'


class Worker(QObject):
    line = Signal(str)
    exited = Signal(int)
    changed = Signal()

    def __init__(self, script):
        super().__init__()
        self.script = script
        self.proc = QProcess(self)
        self.proc.readyReadStandardOutput.connect(self.read)
        self.proc.stateChanged.connect(lambda *_: self.changed.emit())
        self.proc.finished.connect(lambda code, status: self.exited.emit(code))
        self.proc.errorOccurred.connect(self.error)
        self.proc.setStandardErrorFile(str(state / (script + '.log')))

    def error(self, e):
        if e == QProcess.FailedToStart:
            self.exited.emit(-1)

    def read(self):
        while self.proc.canReadLine():
            self.line.emit(bytes(self.proc.readLine()).decode('utf-8').strip())

    @Property(bool, notify=changed)
    def running(self):
        return self.proc.state() != QProcess.NotRunning

    @Slot(str)
    def start(self, arg):
        if self.running:
            self.stop()
        self.proc.start(str(Path(sys.executable).with_name('python.exe')),
                        ['-B', '-X', 'utf8', '-u', str(BASE / self.script), arg])

    @Slot()
    def stop(self):
        if self.running:
            self.proc.kill()
            self.proc.waitForFinished(2000)

    @Slot(str)
    def write(self, data):
        self.proc.write(data.encode('utf-8'))

    @Slot()
    def tap(self):
        winsound.PlaySound(str(BASE/'art/tap.wav'), winsound.SND_FILENAME |
                           winsound.SND_ASYNC | winsound.SND_NODEFAULT)


state = Path(os.environ['LOCALAPPDATA'])/'Kumare'/'state'
state.mkdir(parents=True, exist_ok=True)
app = QGuiApplication(sys.argv)
app.setApplicationName('Kumare')
app.setWindowIcon(QIcon(str(BASE/'art/kumare.png')))
qml = QQmlApplicationEngine()
helper, reader = Worker('bridge.py'), Worker('logtail.py')
ctx = qml.rootContext()
ctx.setContextProperty('helper', helper)
ctx.setContextProperty('reader', reader)
ctx.setContextProperty('menuFile', QUrl.fromLocalFile(str(state/'menu.ini')))
qml.load(QUrl.fromLocalFile(str(BASE/'shell.qml')))
if not qml.rootObjects():
    sys.exit(1)
helper.start('serve')
result = app.exec()
reader.stop()
helper.stop()
sys.exit(result)
