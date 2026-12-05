// ocko.vista-notifications: omarchy.notifications 4.6.0 Layout.js plus one
// marked "Vista:" block. The Vista deck stands on the taskbar (Service.qml), so
// placements are measured from the deck's bottom edge: the newest card sits
// lowest, on the notification area, and older decks stack upwards. Lines 9-102
// are /usr/share/omarchy/shell/plugins/notifications/Layout.js (4.6.0, sha256
// 117d4b1a9b7d486ae83af0373bdc08b873adef4146e3b171816186c4c3748138, lines 1-82).
// Re-diff: diff <(sed -n 9,102p Layout.js) <stock> (only the "Vista:" block).

// Where every card sits: rows in, placements out. Cards are placed absolutely,
// so a card keeps its identity (and its animation) when the one above leaves.
.pragma library

// Collapsed geometry.
var PEEK = 10          // px each card behind the front one drops
var SHRINK = 0.035     // and the scale it loses
var VISIBLE = 3        // cards drawn before the rest just fade out
var FADE = 0.55        // opacity of the last drawn card in a collapsed deck

function groupKeyFor(row) {
  return String(row.groupKey || row.source || row.app || "?")
}

// Rows are newest-first. Returns:
//   decks:      [{ key, rows: [row...] }] in display order, newest deck first
//   placements: { rowKey: { y, height, width, scale, opacity, z, front, hidden } }
//   height:     total height the deck area occupies
//   width:      widest visible card in the deck area
function compute(rows, opts) {
  var expanded = !!opts.expanded
  var gap = opts.gap || 6
  var deckGap = opts.deckGap || 12
  var heightOf = opts.heightOf || function() { return 76 }
  var widthOf = opts.widthOf || function() { return 380 }
  var order = [], byKey = {}
  for (var i = 0; i < rows.length; i++) {
    var key = groupKeyFor(rows[i])
    if (!byKey[key]) { byKey[key] = { key: key, rows: [] }; order.push(key) }
    byKey[key].rows.push(rows[i])
  }

  var decks = order.map(function(key) { return byKey[key] })

  var placements = {}
  var y = 0
  var maxWidth = 0

  for (var k = 0; k < decks.length; k++) {
    var items = decks[k].rows
    var open = expanded && (opts.openDeck === undefined || opts.openDeck === decks[k].key)
    var deckTop = y
    // Shut, every card takes the front card's size, so a taller or wider one
    // behind does not hang out past the stack.
    var frontHeight = heightOf(items[0].key)
    var frontWidth = widthOf(items[0].key)

    for (var r = 0; r < items.length; r++) {
      var item = items[r]
      if (open) {
        var height = heightOf(item.key)
        var width = widthOf(item.key)
        placements[item.key] = {
          y: y, scale: 1, opacity: 1, z: 1000 - r, front: r === 0,
          hidden: false, height: height, width: width
        }
        if (width > maxWidth) maxWidth = width
        y += height + gap
      } else {
        var drawn = r < VISIBLE
        placements[item.key] = {
          height: frontHeight,
          width: frontWidth,
          y: deckTop + r * PEEK,
          scale: Math.max(0.7, 1 - r * SHRINK),
          opacity: r === 0 ? 1 : (drawn ? (r === VISIBLE - 1 ? FADE : 0.85) : 0),
          z: 1000 - r,
          front: r === 0,
          hidden: !drawn
        }
        if (drawn && frontWidth > maxWidth) maxWidth = frontWidth
      }
    }

    if (!open) y = deckTop + frontHeight + Math.min(items.length - 1, VISIBLE - 1) * PEEK
    else y -= gap

    if (k < decks.length - 1) y += deckGap
  }

  // ==================================================== Vista: bottom-up deck
  // Mirror every placement inside the deck: y becomes the distance from the
  // deck's top to the card's top once the deck is flipped, so the front card
  // of the newest deck lands on the bottom edge and the cards behind a shut
  // deck peek out above it. Heights, widths, the deck's total height and
  // everything else stay as computed above, and the scene still reads y from
  // the deck's top, so its hover hit-tests and reachable() need no change.
  var total = Math.max(0, y)
  for (var placed in placements)
    placements[placed].y = total - placements[placed].y - placements[placed].height
  // ==================================================== end Vista

  return { decks: decks, placements: placements, height: Math.max(0, y), width: maxWidth }
}
