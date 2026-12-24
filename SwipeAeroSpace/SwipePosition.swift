/// Number of workspaces a swipe has covered, negative for leftward travel.
/// The first takes `threshold` of travel, each further one `threshold * multiplier`.
/// The multiplier is at least 0.1, which also covers NaN from UserDefaults.
func swipePosition(distance: Float, threshold: Float, multiplier: Float) -> Int {
    let travel = abs(distance)
    guard travel >= threshold else { return 0 }
    let step = threshold * (multiplier >= 0.1 ? multiplier : 0.1)
    let steps = 1 + Int((travel - threshold) / step)
    return distance < 0 ? -steps : steps
}
