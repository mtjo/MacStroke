import CoreGraphics
import XCTest
@testable import EventCapture

final class EventOwnershipTests: XCTestCase {
    // 模拟系统持有原事件直到回调结束，全程不注册全局监听，不投递事件。
    private func assertForwarded(_ callback: (CGEvent) -> Unmanaged<CGEvent>?,
                                 file: StaticString = #filePath, line: UInt = #line) throws {
        weak var probe: CGEvent?
        try autoreleasepool {
            let event = try XCTUnwrap(CGEvent(source: nil))
            probe = event
            XCTAssertTrue(callback(event)?.takeUnretainedValue() === event, file: file, line: line)
        }
        XCTAssertNil(probe, "放行的事件仍被持有", file: file, line: line)
    }

    func testMouseAndWheelForwarding() throws {
        let capture = EventCapture()
        capture.isEnabled = false
        try assertForwarded { capture.handleEvent(type: .leftMouseDown, event: $0) }
        try assertForwarded { capture.handleWheelEvent(type: .scrollWheel, event: $0) }
        capture.isEnabled = true
        try assertForwarded { capture.handleEvent(type: .rightMouseUp, event: $0) }
    }

    func testShortcutForwardingAndConsumption() throws {
        let monitor = ShortcutMonitor()
        monitor.keyCode = 40
        try assertForwarded { monitor.handleEvent(type: .keyDown, event: $0) }
        monitor.keyCode = nil
        try assertForwarded { monitor.handleEvent(type: .keyDown, event: $0) }
        monitor.consumesMatchedEvent = true
        let event = try XCTUnwrap(CGEvent(source: nil))
        XCTAssertNil(monitor.handleEvent(type: .keyDown, event: event))
    }
}
