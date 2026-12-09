import Foundation

/// Source of "now". Production is monotonic; tests advance it by hand.
public protocol WallClock: AnyObject {

    var now: Date { get }
}
