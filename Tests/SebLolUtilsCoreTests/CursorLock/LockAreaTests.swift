import Foundation
import SebLolUtilsCore
import Testing

@Suite("Cursor Lock: lock area")
struct LockAreaTests {

    private let big = LockDisplay(
        id: "A",
        bounds: ScreenRect(x: 0, y: 0, width: 2560, height: 1440),
        scale: 1,
        name: "",
    )
    private let right = LockDisplay(
        id: "B",
        bounds: ScreenRect(x: 2560, y: 0, width: 1920, height: 1080),
        scale: 2,
        name: "B",
    )
    private let window = DetectedWindow(frame: ScreenRect(x: 100, y: 100, width: 1728, height: 1117), mode: .borderless)

    @Test("Game window setting: the detected window's clamp, on the window's display")
    func gameWindow() {
        let area = LockAreaResolver.resolve(.gameWindow, window: window, displays: [big, right])

        #expect(area?.source == .gameWindow(.borderless))
        #expect(area?.clamp == window.clamp)
        #expect(area?.display == big)
    }

    @Test("Game window setting without a detected window: nothing to lock to")
    func gameWindowMissing() {
        #expect(LockAreaResolver.resolve(.gameWindow, window: nil, displays: [big]) == nil)
    }

    @Test("1920 × 1080 centered on a 2560 × 1440 display")
    func centered() {
        let setting = LockAreaSetting(kind: .size(width: 1920, height: 1080, anchor: .centered), displayID: "A")

        let area = LockAreaResolver.resolve(setting, window: nil, displays: [big])

        #expect(area?.rect == ScreenRect(x: 320, y: 180, width: 1920, height: 1080))
        #expect(area?.clamp.rect == ScreenRect(x: 320, y: 180, width: 1919, height: 1079))
        #expect(area?.isClampedToDisplay == false)
    }

    @Test("A size larger than the display shrinks to the display for now; the setting keeps it")
    func clampedToDisplay() {
        let setting = LockAreaSetting(kind: .size(width: 3000, height: 2000, anchor: .centered), displayID: "A")

        let area = LockAreaResolver.resolve(setting, window: nil, displays: [big])

        #expect(area?.rect == big.bounds)
        #expect(area?.isClampedToDisplay == true)
        #expect(setting.kind == .size(width: 3000, height: 2000, anchor: .centered))
    }

    @Test("An offset that would leave the display moves the area back inside")
    func offsetInside() {
        let anchor = LockAnchor.offset(x: 2000, y: 0)
        let setting = LockAreaSetting(kind: .size(width: 1000, height: 800, anchor: anchor), displayID: "A")

        let area = LockAreaResolver.resolve(setting, window: nil, displays: [big])

        #expect(area?.rect == ScreenRect(x: 1560, y: 0, width: 1000, height: 800))
    }

    @Test("A preset follows the game: centered on whichever display the game window is on")
    func presetFollowsGame() {
        let setting = LockAreaSetting(kind: .size(width: 1280, height: 720, anchor: .centered))
        let moved = DetectedWindow(frame: right.bounds, mode: .displaySized)

        let onA = LockAreaResolver.resolve(setting, window: window, displays: [big, right])
        let onB = LockAreaResolver.resolve(setting, window: moved, displays: [big, right])
        let unknown = LockAreaResolver.resolve(setting, window: nil, displays: [big, right])

        #expect(onA?.rect == ScreenRect(x: 640, y: 360, width: 1280, height: 720))
        #expect(onB?.rect == ScreenRect(x: 2880, y: 180, width: 1280, height: 720))
        #expect(unknown == nil)
    }

    @Test("Whole display: the game's display up to its last point")
    func wholeDisplay() {
        let setting = LockAreaSetting(kind: .wholeDisplay)

        let area = LockAreaResolver.resolve(setting, window: window, displays: [big, right])

        #expect(area?.clamp.rect == ScreenRect(x: 0, y: 0, width: 2559, height: 1439))
    }

    @Test("Custom input below 200 pt or not a number is rejected with a message")
    func formValidation() {
        #expect(CustomAreaForm.parse(width: "150", height: "900") == .failure(.tooSmall))
        #expect(CustomAreaForm.parse(width: "wide", height: "900") == .failure(.notANumber))
        let valid = CustomAreaForm.parse(width: " 1600 ", height: "900")

        #expect(valid == .success(CustomAreaSize(width: 1600, height: 900)))
        #expect(CustomAreaError.tooSmall.message == "The area must be at least 200 × 200 pt.")
    }

    @Test("A stored size that is not finite or too small falls back to the game window")
    func sanitized() {
        let nan = LockAreaSetting(kind: .size(width: .nan, height: 900, anchor: .centered))
        let tiny = LockAreaSetting(kind: .size(width: 100, height: 900, anchor: .centered))
        let fine = LockAreaSetting(kind: .size(width: 1600, height: 900, anchor: .offset(x: 0, y: 0)))

        #expect(nan.sanitized == .gameWindow)
        #expect(tiny.sanitized == .gameWindow)
        #expect(fine.sanitized == fine)
    }

    @Test("A custom area is stale once the display layout differs; presets and empty lists never are")
    func staleLayout() {
        let custom = LockAreaSetting(
            kind: .size(width: 1600, height: 900, anchor: .centered),
            displayID: "B",
            layout: DisplayLayout.fingerprint([big, right]),
        )
        let preset = LockAreaSetting(kind: .size(width: 1600, height: 900, anchor: .centered))

        #expect(!custom.isStale(for: [right, big]))
        #expect(custom.isStale(for: [big]))
        #expect(!custom.isStale(for: []))
        #expect(!preset.isStale(for: [big]))
    }

    @Test("The Custom… dialog starts from the detected area's size and display")
    func draftFromDetected() {
        let area = LockAreaResolver.resolve(.gameWindow, window: window, displays: [big, right])

        let draft = CustomAreaDraft.initial(area: area, setting: .gameWindow, displays: [big, right])

        #expect(draft.width == 1728)
        #expect(draft.height == 1117)
        #expect(draft.selectedDisplayID == "A")
        #expect(draft.isCentered)
    }

    @Test("Sizes show pixels too on a Retina display")
    func sizeText() {
        let displays = [big, right]
        let draft = CustomAreaDraft(
            width: 1728,
            height: 1117,
            displays: displays,
            selectedDisplayID: "B",
            isCentered: true,
        )

        #expect(draft.sizeText(width: 1728, height: 1117, displayID: "B") == "1728 × 1117 pt (3456 × 2234 px)")
        #expect(draft.sizeText(width: 1728, height: 1117, displayID: "A") == "1728 × 1117 pt")
    }

    @Test("Custom… position: centered, or whole points from the display's top-left; negative or text is rejected")
    func anchor() {
        #expect(CustomAreaForm.anchor(isCentered: true, x: "junk", y: "") == .success(.centered))
        #expect(CustomAreaForm.anchor(isCentered: false, x: " 10", y: "20 ") == .success(.offset(x: 10, y: 20)))
        #expect(CustomAreaForm.anchor(isCentered: false, x: "-5", y: "0") == .failure(.badOffset))
        #expect(CustomAreaForm.anchor(isCentered: false, x: "left", y: "0") == .failure(.badOffset))
    }

    @Test("The Custom… dialog keeps a stored offset")
    func draftOffset() {
        let setting = LockAreaSetting(kind: .size(width: 1600, height: 900, anchor: .offset(x: 30, y: 40)))

        let draft = CustomAreaDraft.initial(area: nil, setting: setting, displays: [big])

        #expect(!draft.isCentered)
        #expect(draft.offsetX == 30)
        #expect(draft.offsetY == 40)
    }
}
