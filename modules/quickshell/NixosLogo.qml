import QtQuick

Item {
    id: logo

    required property font textFont

    implicitWidth: childrenRect.width
    implicitHeight: childrenRect.height

    Text {
        color: Qt.rgba(0.78, 0.42, 0.88, 1)
        font: logo.textFont
        text: ["          ....", "          '###.", "           '###.", "            '###.", "     .#################.", "    .###################."].join("\n")
    }

    Text {
        color: Qt.rgba(0.36, 0.54, 1, 1)
        font: logo.textFont
        text: ["                     .....    ....", "                      '###.  .###'", "                       '###..###'", "                        '######'", "                         '####'", "                          '###.", "                           '###.", "                            '##'", "                             ''"].join("\n")
    }

    Text {
        color: Qt.rgba(0.2, 0.85, 0.35, 1)
        font: logo.textFont
        text: "\n\n\n\n" + ["                                    ..", "                                   .##.", "                                  .###'", "                                 .###'", "                                .###'", "                               .##########.", "                              .###########'", "                             .###'", "                            .###'", "                           '''''"].join("\n")
    }

    Text {
        color: Qt.rgba(1, 0.93, 0, 1)
        font: logo.textFont
        text: "\n\n\n\n\n\n\n\n\n\n\n\n\n\n" + ["                  '##################'", "                   '################'", "                          '###.", "                           '###.", "                            '###.", "                             ''''"].join("\n")
    }

    Text {
        color: Qt.rgba(1, 0.55, 0, 1)
        font: logo.textFont
        text: "\n\n\n\n\n\n\n\n\n\n\n" + ["            ..", "           .##.", "           '###.", "            '###.", "            .####.", "           .######.", "          .###''###.", "         .###'  '###.", "         ''''    '''''"].join("\n")
    }

    Text {
        color: Qt.rgba(1, 0.3, 0.3, 1)
        font: logo.textFont
        text: "\n\n\n\n\n\n" + ["           .....", "          .###'", "         .###'", ".###########'", "'##########'", "      .###'", "     .###'", "    .###'", "    '##'", "     ''"].join("\n")
    }
}
