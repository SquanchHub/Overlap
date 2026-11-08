/// One time row on the selected day. `minuteOfDay` is minutes after local midnight.
struct SlotRow: Identifiable, Equatable {
  var minuteOfDay: Int
  var state: SlotState
  var id: Int { minuteOfDay }
}
