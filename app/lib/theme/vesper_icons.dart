import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

/// The only icons the app uses: Lucide outline at 1.5 px stroke (the package's
/// weight 300 set). No emojis, no filled or Material icons. Import this class, never
/// the package, so the stroke weight stays consistent.
abstract final class VesperIcons {
  static const IconData brand = LucideIcons300.feather;
  static const IconData capture = LucideIcons300.feather;
  static const IconData search = LucideIcons300.search;
  static const IconData settings = LucideIcons300.settings;
  static const IconData today = LucideIcons300.sun;
  static const IconData stream = LucideIcons300.library;
  static const IconData grimoire = LucideIcons300.calendarDays;
  static const IconData astralSea = LucideIcons300.layers;
  static const IconData dossiers = LucideIcons300.bookOpen;
  static const IconData privateSpace = LucideIcons300.lockKeyhole;
  static const IconData note = LucideIcons300.fileText;
  static const IconData voice = LucideIcons300.micVocal;
  static const IconData waveform = LucideIcons300.audioLines;
  static const IconData edit = LucideIcons300.pencil;
  static const IconData back = LucideIcons300.arrowLeft;

  // Capture surface (spec 02).
  static const IconData attach = LucideIcons300.paperclip;
  static const IconData microphone = LucideIcons300.mic;
  static const IconData close = LucideIcons300.x;
  static const IconData image = LucideIcons300.image;
  static const IconData file = LucideIcons300.fileText;

  /// The one restrained mark a combo or table card may carry (never a badge).
  static const IconData combo = LucideIcons300.squareStack;
  static const IconData table = LucideIcons300.table;

  /// Brain Dump: the long continuous recording mode (spec 02 task 8.2).
  static const IconData brainDump = LucideIcons300.audioLines;

  /// Playing a voice note or one slice of a Brain Dump.
  static const IconData play = LucideIcons300.play;
  static const IconData pause = LucideIcons300.pause;

  /// The subtle "try the failed steps again" mark on a partly digested card.
  static const IconData retry = LucideIcons300.rotateCw;

  /// A saved link, and the stand-in when its favicon cannot be shown.
  static const IconData link = LucideIcons300.link;

  /// Opening and saving an original in the inspection view.
  static const IconData openOriginal = LucideIcons300.externalLink;
  static const IconData download = LucideIcons300.download;

  /// The date control of a to-do.
  static const IconData dueDate = LucideIcons300.calendarDays;

  /// Pinning keeps a memory crisp. It replaces "archive": nothing in Vesper is
  /// archived away (GR-03).
  static const IconData pin = LucideIcons300.pin;
  static const IconData unpin = LucideIcons300.pinOff;

  /// Smart Expiry: a memory that dissolves by itself (spec 03, task 6).
  static const IconData expiry = LucideIcons300.hourglass;

  /// The card's quiet menu, shown on hover and focus only.
  static const IconData more = LucideIcons300.ellipsis;

  /// Lane headers fold and unfold.
  static const IconData laneOpen = LucideIcons300.chevronDown;
  static const IconData laneClosed = LucideIcons300.chevronRight;

  /// Swipe-left tray (spec 03, task 7.2).
  static const IconData done = LucideIcons300.check;
  static const IconData snooze = LucideIcons300.alarmClock;

  /// The compact toggle beside the search field that folds the vibe and color rows away.
  static const IconData filters = LucideIcons300.slidersHorizontal;

  // Search filters (spec 04, task 2.4): one quiet outline glyph per kind of filter.
  static const IconData filterTime = LucideIcons300.calendarDays;
  static const IconData filterPerson = LucideIcons300.user;
  static const IconData filterPlace = LucideIcons300.mapPin;
  static const IconData filterWeather = LucideIcons300.cloudRain;
  static const IconData filterDayPart = LucideIcons300.moon;
  static const IconData filterMood = LucideIcons300.sparkles;
  static const IconData filterColor = LucideIcons300.palette;
  static const IconData filterLayout = LucideIcons300.layoutTemplate;
  static const IconData filterVoice = LucideIcons300.mic;
  static const IconData filterImage = LucideIcons300.image;
  static const IconData filterLink = LucideIcons300.link;
  static const IconData filterNote = LucideIcons300.fileText;

  /// Remove a filter chip.
  static const IconData removeFilter = LucideIcons300.x;

  // Compile (spec 04, task 11): task items, the selection mark, copy.
  static const IconData taskOpen = LucideIcons300.square;
  static const IconData taskDone = LucideIcons300.squareCheck;
  static const IconData copy = LucideIcons300.copy;
  static const IconData selectThread = LucideIcons300.listChecks;

  // The Astral Sea camera (spec 04, task 9.2).
  static const IconData zoomIn = LucideIcons300.plus;
  static const IconData zoomOut = LucideIcons300.minus;
  static const IconData fitMap = LucideIcons300.maximize;

  // The Temporal Grimoire (spec 05): month and week stepping, adding a task, undo.
  static const IconData previous = LucideIcons300.chevronLeft;
  static const IconData next = LucideIcons300.chevronRight;
  static const IconData addTask = LucideIcons300.plus;
  static const IconData undo = LucideIcons300.undo2;
  static const IconData monthView = LucideIcons300.calendar;

  /// Split a goal into 10-minute starter steps (spec 05, task 3).
  static const IconData microSteps = LucideIcons300.listTodo;

  // Notifications (spec 05, task 4): the header bell, an unread bell, alerts switched off.
  static const IconData bell = LucideIcons300.bell;
  static const IconData bellUnread = LucideIcons300.bellDot;
  static const IconData bellOff = LucideIcons300.bellOff;

  /// The header sound toggle (spec 06, task 2.2): sound on, sound muted.
  static const IconData soundOn = LucideIcons300.volume2;
  static const IconData soundOff = LucideIcons300.volumeX;

  /// Memory Echo and the demo controls (spec 05, tasks 5 and 6).
  static const IconData echo = LucideIcons300.audioLines;
  static const IconData shuffle = LucideIcons300.shuffle;
  static const IconData demo = LucideIcons300.flaskConical;

  /// The citation and answer mark (spec 04, task 5).
  static const IconData quote = LucideIcons300.quote;

  // People Dossiers (spec 04, task 8): what a person shared, and the optional rename and merge.
  static const IconData recommendBook = LucideIcons300.bookMarked;
  static const IconData recommendTool = LucideIcons300.wrench;
  static const IconData recommendPlace = LucideIcons300.mapPin;
  static const IconData recommendOrganization = LucideIcons300.building2;
  static const IconData renamePerson = LucideIcons300.userPen;
  static const IconData mergePeople = LucideIcons300.merge;
}
