import Foundation

/// Source of "now". Production is monotonic; tests advance it by hand.
public protocol Clock: AnyObject {

    var now: Date { get }
}
