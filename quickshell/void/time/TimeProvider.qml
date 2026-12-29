pragma Singleton

import Quickshell
import QtQuick

Singleton {
  id: root

  readonly property string localDateTime: {
    Qt.formatDateTime(clock.date, "ddd MMM d HH:mm");
  }

  readonly property string utcDateTime: {
      Qt.formatDateTime(clock.date.toISOString(), "MMM d HH:mm UTC");
  }

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }
}
