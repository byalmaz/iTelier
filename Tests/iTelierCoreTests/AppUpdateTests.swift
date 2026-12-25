import Foundation
import XCTest
@testable import iTelierCore

final class AppUpdateTests: XCTestCase {
    private func newest(_ json: String, _ current: Int = 47) throws -> AppUpdate? { try AppUpdate.newest(in: Data(json.utf8), newerThan: current) }
    private func release(_ tag: String, _ name: String, draft: Bool = false) -> String {
        "{\"tag_name\":\"\(tag)\",\"name\":\"\(name)\",\"draft\":\(draft),\"prerelease\":true,\"html_url\":\"https://exemple.test/piege\"}"
    }

    func testTheHighestPublishedBuildIsAnnounced() throws {
        let list = "[" + [release("v0.2.0-beta.8", "iTelier 0.2.0 — build 48"), release("v0.2.0-beta.9", "iTelier 0.2.0 — build 49"),
                          release("v0.3.0", "iTelier 0.3.0 — build 60", draft: true)].joined(separator: ",") + "]"
        let update = try newest(list)
        XCTAssertEqual(update?.build, 49)
        XCTAssertEqual(update?.page.absoluteString, "https://github.com/byalmaz/iTelier/releases/tag/v0.2.0-beta.9")
        XCTAssertNil(try newest(list, 49))
    }

    func testUnexpectedAnswersNeverProduceALink() throws {
        XCTAssertNil(try newest("[]"))
        for tag in ["../../autre", "v1/../../x", "v1?x=1", "beta", ""] { XCTAssertNil(try newest("[" + release(tag, "iTelier build 99") + "]"), tag) }
        XCTAssertNil(try newest("[" + release("v1.0", "iTelier sans numero") + "]"))
        XCTAssertThrowsError(try newest("{\"message\":\"API rate limit exceeded\"}"))
        XCTAssertThrowsError(try AppUpdate.newest(in: Data(count: AppUpdate.limit + 1), newerThan: 1))
    }
}
