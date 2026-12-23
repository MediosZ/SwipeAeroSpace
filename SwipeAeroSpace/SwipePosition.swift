/// Number of workspaces a swipe has covered, negative for leftward travel.
/// The first takes `threshold` of travel, each further one `threshold * multiplier`.
func swipePosition(distance: Float, threshold: Float, multiplier: Float) -> Int {
    let travel = abs(distance)
    guard travel >= threshold else { return 0 }
    let steps = 1 + Int((travel - threshold) / (threshold * multiplier))
    return distance < 0 ? -steps : steps
}
